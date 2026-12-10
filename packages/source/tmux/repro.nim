## `tmux` built from the upstream 3.8a release source distribution.
##
## A source realization of the `tmux` package `repro_dsl_stdlib` declares.
## It links the catalog's `libevent` (event loop) and `ncurses` (terminfo
## only: tmux paints the terminal itself and never calls the curses window
## layer).
##
## ## Where the digest comes from
##
## tmux publishes no checksum file for its release tarballs, so the sha256
## below was computed over the bytes downloaded from the release URL.
## nixpkgs builds 3.8 from the git tag and Spack's newest is 3.6a, so
## neither pins a digest this one can be compared against.
##
## Build status: built in the cloud sandbox (V2).
##
## ## What the version pins
##
## 3.8a, the current release. The Windows realization in the standard
## library repackages MSYS2's 3.6a; 3.7 fixed a write before the start of a
## buffer when parsing empty clipboard or palette replies, and a base64
## decode buffer too small for unpadded clipboard data.
##
## ## Why the release tarball and not the git tag
##
## The tarball carries the generated `configure` and the yacc output
## `cmd-parse.c`. nixpkgs builds the tag and so needs `autoreconfHook` and
## `bison`; this recipe needs neither.
##
## ## Prior art, and where this differs
##
## nixpkgs (`pkgs/by-name/tm/tmux/package.nix`) configures with
## `--sysconfdir=/etc --localstatedir=/var`, as here. It also turns on
## sixel images, utempter, utf8proc and systemd; Spack's builtin `tmux`
## package turns all of them off (it offers `utf8proc`, `static` and
## `jemalloc` variants, each off by default). This recipe offers `sixel`,
## off as upstream ships it: it adds a decoder for image data that any
## program running in a pane can send. utempter, utf8proc, systemd and
## jemalloc are not offered because the libraries they need are not
## dependencies of this recipe.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TmuxVersion* = "3.8a"
  TmuxSourceUrl* =
    "https://github.com/tmux/tmux/releases/download/" & TmuxVersion &
    "/tmux-" & TmuxVersion & ".tar.gz"
  TmuxSourceSha256* =
    "fabf29af2d69e2760f3d07aed912f281907290a25ec4459e31e4b8cff154d0c9"

  TmuxSixelConfigKey* = "package.tmuxSource.sixel"
    ## The key of the `sixel` option the `config:` block declares.

  TmuxBaseConfigureOptions* = [
    # No `--disable-dependency-tracking` here, unlike the catalog's other
    # autotools recipes. The build runs outside the source tree, and the
    # replacement functions configure picks for this libc (`compat/*.o`,
    # from `LIBOBJS`) have no rule that creates their `compat/` directory.
    # Only dependency tracking makes config.status create `compat/.deps`
    # and with it `compat/`. Without it, make stops with "can't create
    # compat/freezero.o".
    #
    # The same paths nixpkgs passes: the server reads `/etc/tmux.conf`.
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    # Without this, configure compiles and RUNS three probes that ask the
    # build machine's terminfo database whether it knows `screen-256color`,
    # `tmux` and `tmux-256color`, and bakes the last one that answers into
    # the binary as the default `TERM` for panes. That makes the binary
    # depend on what the build host happens to have installed. The
    # catalog's ncurses installs `tmux-256color`, which is the answer the
    # probes give wherever it is present -- nixpkgs' builds included.
    "--with-TERM=tmux-256color",
    # configure refuses to continue without a yacc on PATH, although the
    # tarball already carries `cmd-parse.c` generated from `cmd-parse.y`
    # and make never regenerates it. This answers that one check; if the
    # parser ever did need regenerating, the build would fail on the
    # missing `yacc` instead of using a stale one.
    "ac_cv_prog_found_yacc=yes",
    # The catalog's ncurses splits terminfo into `libtinfow` and installs no
    # pkg-config files. Left to search, configure finds `setupterm` in
    # `-ltinfow` and then appends `-lncurses` anyway, which this ncurses
    # (wide-character only) does not have. These two are pkg.m4's documented
    # stand-ins for the `tinfow` module, the first one configure asks for,
    # so it links `-ltinfow` and nothing else. pkg.m4 only accepts the pair
    # when both are non-empty: `_DEFAULT_SOURCE` is already implied by the
    # `_GNU_SOURCE` configure defines, so it changes no declaration.
    "LIBTINFOW_CFLAGS=-D_DEFAULT_SOURCE",
    "LIBTINFOW_LIBS=-ltinfow",
  ]

func tmuxConfigureOptions*(sixel: bool = false): seq[string] =
  ## The configure options for one setting of the `sixel` option. A pure
  ## function, so the build and the tests render the same flags.
  result = @TmuxBaseConfigureOptions
  if sixel:
    result.add("--enable-sixel")

proc tmuxSixelRequested*(): bool =
  ## The `sixel` option as this build sees it: `false` unless overridden.
  readConfigurable[bool](TmuxSixelConfigKey)

package tmuxSource:
  versions:
    "3.8a":
      sourceRevision = TmuxVersion
      sourceUrl = TmuxSourceUrl
      sourceRepository = "https://github.com/tmux/tmux.git"

  fetch:
    url: TmuxSourceUrl
    sha256: TmuxSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # configure finds libevent through `libevent_core.pc`.
    "pkg-config"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    "libevent"
    "ncurses"

  config:
    ## Build sixel image support (`--enable-sixel`). Off by default, as
    ## upstream ships it; nixpkgs turns it on.
    sixel: bool = false

  executable tmux:
    discard

  build:
    setCurrentOwningPackageOverride("tmuxSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = tmuxConfigureOptions(
          sixel = tmuxSixelRequested()),
        # Upstream's install hook writes the man page it installs
        # (`tmux.1.mdoc`, `tmux.1` with the sysconfdir filled in) beside
        # `tmux.1` in `$(srcdir)`, even when the build runs out of tree.
        # The source tree is otherwise read-only to these actions, and
        # `make install` is refused without this.
        allowSourceWrites = true)
      discard pkg.executable("tmux")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libevent"
    # `libtinfow`, and the terminfo database that holds `tmux-256color`,
    # the `TERM` every pane starts with.
    "ncurses"
