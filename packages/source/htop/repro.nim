## `htop` built from the upstream 3.5.3 release source distribution.
##
## A source realization of the `htop` identity under
## `packages/interfaces/htop`. It links the catalog's `ncurses` and nothing
## else.
##
## ## Where the digest comes from
##
## Upstream publishes a `.sha256` file beside each release tarball; the
## digest below is the one in `htop-3.5.3.tar.xz.sha256`, and the
## downloaded bytes hash to it.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Prior art, and where this differs
##
## Spack's builtin `htop` package offers `unicode` (on), `hwloc` (off) and
## `debug` (off) variants. This recipe offers `unicode` and `debug` with the
## same defaults; hwloc is not a dependency here, so it is pinned off.
##
## nixpkgs (`pkgs/by-name/ht/htop/package.nix`) also passes
## `--enable-unicode --sysconfdir=/etc --enable-affinity`, as here, and on
## Linux adds libcap (`--enable-capabilities`), libnl (`--enable-delayacct`),
## lm_sensors (`--enable-sensors`) and a systemd meter. None of those
## libraries is a dependency of this recipe, so each of those features is
## pinned off: configure would otherwise turn it on whenever the build
## machine happens to have the library, and the binary would depend on what
## the build host had installed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HtopVersion* = "3.5.3"
  HtopSourceUrl* =
    "https://github.com/htop-dev/htop/releases/download/" & HtopVersion &
    "/htop-" & HtopVersion & ".tar.xz"
  HtopSourceSha256* =
    "a8b164386494cb85bb255a415a3f5f80afe7a0c4491da5d113b3a0f951087e65"

  HtopUnicodeConfigKey* = "package.htopSource.unicode"
    ## The key of the `unicode` option the `config:` block declares.
  HtopDebugConfigKey* = "package.htopSource.debug"
    ## The key of the `debug` option the `config:` block declares.

  HtopBaseConfigureOptions* = [
    "--disable-dependency-tracking",
    # htoprc's system-wide fallback is `/etc/htoprc`, as in nixpkgs.
    "--sysconfdir=/etc",
    # glibc's `sched_setaffinity`; needs no library.
    "--enable-affinity",
    # Each of these defaults to "check", i.e. on when the build machine has
    # the library. None of the libraries is declared above.
    "--disable-hwloc",
    "--disable-capabilities",
    "--disable-delayacct",
    "--disable-sensors",
    "--disable-demangling",
    "--without-libunwind",
    "--disable-backtrace",
    "--disable-pcp",
    # The catalog's ncurses splits terminfo into `libtinfow` and installs no
    # pkg-config files. Without these two, configure would ask pkg-config,
    # which could answer with the build machine's own ncurses, and then
    # guess. Setting both is htop's documented override, and it skips both.
    "CURSES_CFLAGS=",
    "CURSES_LIBS='-lncursesw -ltinfow'",
  ]

func htopConfigureOptions*(unicode: bool = true;
                           debug: bool = false): seq[string] =
  ## The configure options for one setting of the `unicode` and `debug`
  ## options. A pure function, so the build and the tests render the same
  ## flags.
  result = @HtopBaseConfigureOptions
  result.add(if unicode: "--enable-unicode" else: "--disable-unicode")
  result.add(if debug: "--enable-debug" else: "--disable-debug")

proc htopUnicodeRequested*(): bool =
  ## The `unicode` option as this build sees it: `true` unless overridden.
  readConfigurable[bool](HtopUnicodeConfigKey)

proc htopDebugRequested*(): bool =
  ## The `debug` option as this build sees it: `false` unless overridden.
  readConfigurable[bool](HtopDebugConfigKey)

package htopSource:
  versions:
    "3.5.3":
      sourceRevision = HtopVersion
      sourceUrl = HtopSourceUrl
      sourceRepository = "https://github.com/htop-dev/htop.git"

  fetch:
    url: HtopSourceUrl
    sha256: HtopSourceSha256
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
    "xz"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    "ncurses"

  config:
    ## Wide-character display (`--enable-unicode`). On by default, as in
    ## Spack and nixpkgs.
    unicode: bool = true
    ## Asserts, internal sanity checks and full debug information
    ## (`--enable-debug`). Off by default, as in Spack.
    debug: bool = false

  executable htop:
    discard

  build:
    setCurrentOwningPackageOverride("htopSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = htopConfigureOptions(
          unicode = htopUnicodeRequested(),
          debug = htopDebugRequested()))
      discard pkg.executable("htop")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses"
