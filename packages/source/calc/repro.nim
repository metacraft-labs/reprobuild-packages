## calc, Landon Curt Noll's C-style arbitrary-precision calculator: the
## `calc` command and the `libcalc` library, built from the upstream release
## source distribution.
##
## Release: calc 2.17.0.2 (tagged `v2.17.0.2` and `prod-2.17.0.2` on
## 2026-09-29), the latest production release; GitHub marks it "Latest".
## The 3.0 tags are experimental and live on a separate branch.
## Digest: upstream publishes no checksum. The SHA-256 was computed over the
## bytes downloaded from `CalcSourceUrl` on 2026-12-10 and matches the
## digest Nixpkgs records for the same release tarball. The source comes
## from upstream's own mirror (isthe.com): the GitHub release asset for
## 2.17.0.2 answers 404, though the same asset name serves 2.17.0.1.
## Build: built in the cloud sandbox (V2): a path-mode `repro build` on
## Linux x86_64 with GCC 15.2 and glibc 2.42, against the catalog's readline
## and ncurses built from source. `calc -v` reports 2.17.0.2, `calc 2^200`
## prints 2^200, and `calc` links libreadline, libhistory and libtinfow.
##
## Prior art: Nixpkgs `pkgs/by-name/ca/calc/package.nix` (2.17.0.2) runs
## `make` with `T=$(out)`, installation directories relative to it,
## `DEFAULT_LIB_INSTALL_PATH=$(out)/lib`,
## `EXTRA_CFLAGS=-Wno-error=format-security`, and, with its
## `enableReadline` option (on by default), `READLINE_LIB=-lreadline
## USE_READLINE=-DUSE_READLINE`, against ncurses and readline, with `man`
## installed for the build. Spack has no calc package. The recipe follows
## Nixpkgs and mirrors `enableReadline` as the `readline` configurable, on by
## default. It differs in these ways:
##
## - It keeps upstream's Linux directories under `/usr` (`/usr/bin`,
##   `/usr/lib`, `/usr/include/calc`, `/usr/share/calc`) and sets `T` (the
##   install root) only when installing. `make` writes the help and library
##   search paths into `conf.h` with `T` in front, so `T` must be empty while
##   `calc` is compiled.
## - It sets `LDCONFIG=` for the install, so `make install` does not run
##   `ldconfig -v` on the build machine.
## - It sets `MAN=:` instead of providing `man`. `make` formats the manual
##   page into `calc.usage` only to build a preformatted (cat) page, which
##   `make install` installs only when `CATDIR` is set; it is not set. The
##   troff manual page is installed as usual.
## - It sets `READLINE_EXTRAS=-lhistory -ltinfow` where upstream's default
##   links `-lncurses`: the catalog's ncurses installs only the
##   wide-character libraries, and its readline takes the terminfo functions
##   from `libtinfow`. Nixpkgs keeps the default, because its ncurses also
##   installs the narrow names as links.
##
## Like Nixpkgs, it passes `EXTRA_CFLAGS=-Wno-error=format-security`. calc
## compiles with `-Wno-format`, and a compiler that adds
## `-Werror=format-security` by default (as hardened toolchains do) then
## rejects every compile, including the probe programs `make` builds first.
##
## The `readline` configurable only changes the `make` variables; `readline`
## and `ncurses` stay declared build and runtime dependencies either way,
## because dependency blocks are resolved when the recipe is compiled.
##
## The build is upstream's Makefile, run with GNU make and bash (it sets
## `SHELL= bash`). It compiles and runs small probe programs on the build
## machine, so a cross build is not supported. `DEFAULT_LIB_INSTALL_PATH`
## replaces upstream's run path, which starts with the build directory.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CalcVersion* = "2.17.0.2"
  CalcSourceUrl* =
    "https://www.isthe.com/chongo/src/calc/calc-2.17.0.2.tar.bz2"
  CalcSourceSha256* =
    "43f89374971726e1d7d7b711a3f693d2dc6850553e543372173618705e57e7f4"
  CalcSourceRepository* = "https://github.com/lcn2/calc"
  CalcReadlineConfigKey* = "package.calcSource.readline"
    ## The key of the `readline` configurable the `config:` block declares.
  CalcLibraryDeps* = ["readline >=8", "ncurses >=6"]
  CalcMakeVars* = [
    "DEFAULT_LIB_INSTALL_PATH=/usr/lib",
    "MAN=:",
    "EXTRA_CFLAGS=-Wno-error=format-security",
  ]
  CalcReadlineMakeVars* = [
    "USE_READLINE=-DUSE_READLINE",
    "READLINE_LIB=-lreadline",
    "READLINE_EXTRAS=-lhistory -ltinfow",
  ]
  CalcNoReadlineMakeVars* = [
    "USE_READLINE=",
    "READLINE_LIB=",
    "READLINE_EXTRAS=",
  ]
  CalcInstallMakeVars* = ["T=$(DESTDIR)", "LDCONFIG="]

proc calcReadlineRequested*(): bool =
  ## Whether this build links GNU readline for line editing: the `readline`
  ## configurable, `true` unless overridden.
  readConfigurable[bool](CalcReadlineConfigKey)

proc calcMakeVars*(readline: bool): seq[string] =
  ## The `make` variables shared by the build and the install.
  result = @CalcMakeVars
  if readline:
    result.add(@CalcReadlineMakeVars)
  else:
    result.add(@CalcNoReadlineMakeVars)

package calcSource:
  versions:
    "2.17.0.2":
      sourceRevision = "v2.17.0.2"
      sourceUrl = CalcSourceUrl
      sourceRepository = CalcSourceRepository

  fetch:
    url: CalcSourceUrl
    sha256: CalcSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C compiler, the build driver and the shell the Makefile names.
    "gcc >=11"
    "make >=4"
    "bash"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "bzip2"
    # The Makefile's own commands.
    "sed"
    "grep"
    "awk"
    "cmp"
    "head"
    "touch"
    "ln"
    "gzip"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # Line editing and command history (`-lreadline -lhistory -lncurses`).
    "readline >=8"
    "ncurses >=6"

  config:
    ## Link GNU readline for line editing and history (`USE_READLINE`). On
    ## by default, as Nixpkgs' `enableReadline`. Without it, `calc` uses its
    ## own line editor.
    readline: bool = true

  executable calc:
    discard

  library libCalc:
    discard

  build:
    setCurrentOwningPackageOverride("calcSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = calcMakeVars(calcReadlineRequested()),
        installMakeVars = @CalcInstallMakeVars)
      discard pkg.executable("calc")
      discard pkg.library("libCalc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `calc` and `libcalc` link libreadline, libhistory and libncurses.
    "readline >=8"
    "ncurses >=6"
