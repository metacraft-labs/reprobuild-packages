## `nnn` from source: the small ncurses file manager (n³).
##
## Upstream: https://github.com/jarun/nnn. A single C file built by a plain
## Makefile with no configure step, so the recipe goes through the autotools
## constructor with `skipConfigure = true` (the shape `gdisk` uses) and hands
## upstream's `O_*` switches to `make` as command-line assignments.
##
## ## What the version pins
##
## 5.3, upstream's latest release. The source is the release tarball upstream
## attaches to the GitHub release (`nnn-v5.3.tar.gz`, top directory
## `nnn-5.3/`). Upstream publishes no checksum or signature file for it, so the
## SHA-256 below was computed over the bytes downloaded from that URL
## (2026-12-10). Not built yet: in the cloud sandbox the path-mode build of
## the catalog's `ncurses`, which nnn links, failed for host reasons, so nnn
## itself was not built.
##
## ## Build options
##
## `NnnOptions` mirrors the knobs the prior art exposes: Nixpkgs' `withIcons`,
## `withNerdIcons`, `withEmojis`, `withPcre` and `extraMakeFlags`, and Spack's
## `mouse`, `pcre`, `readline`, `icons`, `colemak`, `gitstatus`, `namefirst`
## and `restorepreview` variants. The defaults are upstream's and Nixpkgs':
## no icons (so `O_NERD` stays off and no Nerd Font is needed), POSIX regex
## rather than PCRE2, mouse on, and readline OFF -- the 5.x Makefile defaults
## to `O_NORL := 1`, and Nixpkgs' build, which leaves it there, does not link
## readline either. Spack defaults to emoji icons and the git-status patch;
## this recipe keeps upstream's plain build instead, because the patches are
## source rewrites upstream marks as user patches.
##
## ## Dependencies
##
## ncurses is the only library. The catalog's ncurses is the wide-character
## build with the terminfo library split out and no `.pc` files, so the
## curses flags are passed explicitly (`LDLIBS_CURSES`) instead of through the
## Makefile's `pkg-config ncursesw` probe. At run time nnn opens files through
## `file(1)`, `xdg-open` and `sed`; Nixpkgs puts `file`, `which` and `sed` on
## its wrapper's PATH. Those are host tools here and are not part of this
## prefix.
##
## ## What is installed
##
## `bin/nnn` and `nnn.1` (upstream `install`), the desktop entry and icons
## (upstream `install-desktop`), the bash, fish and zsh completions, and the
## `plugins/` and `misc/quitcd/` helpers under `share/nnn/`, as Nixpkgs does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NnnVersion* = "5.3"
  NnnSourceUrl* = "https://github.com/jarun/nnn/releases/download/v" &
    NnnVersion & "/nnn-v" & NnnVersion & ".tar.gz"
  NnnSourceSha256* =
    "c626d57d0aaa5effe04a7e8c24ec9000bc3aca012461b821ecd3c81f5131bb6d"

type
  NnnIcons* = enum
    ## One icon set at most; upstream's Makefile refuses two.
    niNone            ## no icons (upstream and Nixpkgs default)
    niEmoji           ## `O_EMOJI=1` (Nixpkgs `withEmojis`, Spack `icons=emoji`)
    niNerd            ## `O_NERD=1` (Nixpkgs `withNerdIcons`, Spack `icons=nerd`)
    niIconsInTerminal ## `O_ICONS=1` (Nixpkgs `withIcons`)

  NnnOptions* = object
    icons*: NnnIcons
    pcre*: bool           ## `O_PCRE2=1`, links libpcre2-8
    readline*: bool       ## `O_NORL=0`, links libreadline
    mouse*: bool          ## `O_NOMOUSE=1` when false
    colemak*: bool        ## upstream user patch `patches/colemak`
    gitstatus*: bool      ## upstream user patch `patches/gitstatus`
    namefirst*: bool      ## upstream user patch `patches/namefirst`
    restorepreview*: bool ## upstream user patch `patches/restorepreview`
    extraMakeFlags*: seq[string]

const DefaultNnnOptions* = NnnOptions(icons: niNone, pcre: false,
  readline: false, mouse: true)

proc nnnMakeVars*(opts: NnnOptions): seq[string] =
  ## The `make` command-line assignments for `opts`. Every switch is spelled
  ## out, the defaults included, so the build does not depend on what the
  ## Makefile's own defaults happen to be.
  result = @[
    "PREFIX=/usr",
    "O_NORL=" & (if opts.readline: "0" else: "1"),
    "O_PCRE2=" & (if opts.pcre: "1" else: "0"),
    "O_NOMOUSE=" & (if opts.mouse: "0" else: "1"),
    "O_EMOJI=" & (if opts.icons == niEmoji: "1" else: "0"),
    "O_NERD=" & (if opts.icons == niNerd: "1" else: "0"),
    "O_ICONS=" & (if opts.icons == niIconsInTerminal: "1" else: "0"),
    "O_COLEMAK=" & (if opts.colemak: "1" else: "0"),
    "O_GITSTATUS=" & (if opts.gitstatus: "1" else: "0"),
    "O_NAMEFIRST=" & (if opts.namefirst: "1" else: "0"),
    "O_RESTOREPREVIEW=" & (if opts.restorepreview: "1" else: "0"),
    # The catalog's ncurses: wide-character, terminfo split out, no `.pc`.
    "CFLAGS_CURSES=",
    "LDLIBS_CURSES=-lncursesw -ltinfow",
  ]
  for flag in opts.extraMakeFlags:
    result.add(flag)

proc nnnPostInstallCommands*(): seq[string] =
  ## What upstream's `install` target leaves out and Nixpkgs installs. Runs
  ## from the staging tree; the configured copy of the source is its parent
  ## (`<build>/out` is the DESTDIR the constructor stages into).
  let src = "\"$REPRO_AUTOTOOLS_INSTALL_ROOT\"/.."
  let usr = "\"$REPRO_AUTOTOOLS_INSTALL_ROOT\"/usr"
  @[
    "cd " & src & " && make install-desktop PREFIX=/usr DESTDIR=\"$REPRO_AUTOTOOLS_INSTALL_ROOT\"",
    "mkdir -p " & usr & "/share/bash-completion/completions " & usr &
      "/share/fish/vendor_completions.d " & usr & "/share/zsh/site-functions " &
      usr & "/share/nnn",
    "cp " & src & "/misc/auto-completion/bash/nnn-completion.bash " & usr &
      "/share/bash-completion/completions/nnn",
    "cp " & src & "/misc/auto-completion/fish/nnn.fish " & usr &
      "/share/fish/vendor_completions.d/nnn.fish",
    "cp " & src & "/misc/auto-completion/zsh/_nnn " & usr &
      "/share/zsh/site-functions/_nnn",
    "cp -R " & src & "/plugins " & usr & "/share/nnn/plugins",
    "cp -R " & src & "/misc/quitcd " & usr & "/share/nnn/quitcd",
  ]

package nnnSource:
  versions:
    "5.3":
      sourceRevision = "v" & NnnVersion
      sourceUrl = NnnSourceUrl
      sourceRepository = "https://github.com/jarun/nnn"

  fetch:
    url: NnnSourceUrl
    sha256: NnnSourceSha256
    # The tarball's single top directory is `nnn-5.3/`.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The Makefile probes `pkg-config ncursesw` before reading the
    # LDLIBS_CURSES override, so the probe must be runnable.
    "pkg-config"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable nnn:
    discard

  build:
    setCurrentOwningPackageOverride("nnnSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
                                  configureOptions = nnnMakeVars(DefaultNnnOptions),
                                  skipConfigure = true,
                                  postInstallCommands = nnnPostInstallCommands())
      discard pkg.executable("nnn")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
