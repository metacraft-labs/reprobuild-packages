## PARI/GP, the computer algebra system for number theory: the `gp`
## calculator and the `libpari` library, built from the upstream release
## source distribution.
##
## Release: PARI/GP 2.19.1 (released 2026-11-14), the latest stable release
## (PARI marks stable lines with an odd minor version).
## Digest: the SHA-256 upstream publishes on its download page,
## https://pari.math.u-bordeaux.fr/download.html ("sha256sum: 419553b1...").
## The bytes downloaded from `PariSourceUrl` match it.
## Build: not built.
##
## Prior art: Nixpkgs `pkgs/by-name/pa/pari/package.nix` (2.17.3) runs
## `Configure --with-gmp --with-readline --mt=pthread` (`--mt=pthread` is its
## `withThread` option, on by default) with `LD=$CC`, and makes `all` (gp and
## the TeX manuals) against gmp, readline, perl, libx11 and texliveBasic.
## Spack has no PARI package. The recipe follows Nixpkgs and mirrors
## `withThread` as the `threads` configurable, on by default. It differs in
## these ways:
##
## - It makes `gp` instead of `all`, so no TeX manuals are typeset and TeX is
##   not a build dependency. `make install` still installs the TeX sources,
##   which `gphelp` (gp's `??` help) reads.
## - It pins `--graphic=svg`. Without X11 or FLTK, `--graphic=auto` settles on
##   SVG anyway; pinning it keeps a build machine that has X11 headers from
##   making a different `gp`. High-resolution plots are written as SVG files
##   and opened with `$GP_SVG_VIEWER`.
## - It does not set `LD`: `Configure` links with `$CC` when `LD` is unset, as
##   it is in the build environment.
## - It checks after `Configure` that the GMP kernel and readline were found.
##   `Configure` falls back to PARI's native kernel, or to no line editing,
##   without failing.
##
## `Configure` is upstream's hand-written script. It writes its makefiles
## into the source tree (`Makefile` and `Olinux-x86_64/`), so the build runs
## in the source tree. Its default make goal only prints help, so the build
## names `gp`. `STRIP=:` keeps `make install` from stripping `gp` only when a
## `strip` command happens to be on the build machine's PATH.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PariVersion* = "2.19.1"
  PariSourceUrl* =
    "https://pari.math.u-bordeaux.fr/pub/pari/unix/pari-2.19.1.tar.gz"
  PariSourceSha256* =
    "419553b11ff8c3ecb8e9031b7d91d7cee003a5d721e685fcb499565c96fe2943"
  PariSourceRepository* = "https://pari.math.u-bordeaux.fr/git/pari.git"
  PariThreadsConfigKey* = "package.pariSource.threads"
    ## The key of the `threads` configurable the `config:` block declares.
  PariLibraryDeps* = ["gmp >=6", "readline >=8", "ncurses >=6"]
  PariConfigureOptions* = ["--with-gmp", "--with-readline", "--graphic=svg"]
  PariThreadsOption* = "--mt=pthread"
  PariMakeVars* = [".DEFAULT_GOAL=gp", "STRIP=:"]
  PariKernelCheck* = "grep -q \"^kernlvl1='gmp'\" Olinux-*/pari.cfg"
    ## Fails the configure step when `Configure` did not find GMP.
  PariReadlineCheck* = "grep -q \"^readline='[^']\" Olinux-*/pari.cfg"
    ## Fails the configure step when `Configure` did not find readline.

proc pariThreadsRequested*(): bool =
  ## Whether this build asks for the POSIX-threads engine: the `threads`
  ## configurable, `true` unless overridden.
  readConfigurable[bool](PariThreadsConfigKey)

proc pariConfigureOptions*(threads: bool): seq[string] =
  ## The options the recipe passes to `Configure` after `--prefix=/usr`.
  result = @PariConfigureOptions
  if threads:
    result.add(PariThreadsOption)

package pariSource:
  versions:
    "2.19.1":
      sourceRevision = PariVersion
      sourceUrl = PariSourceUrl
      sourceRepository = PariSourceRepository

  fetch:
    url: PariSourceUrl
    sha256: PariSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C compiler and the build driver.
    "gcc >=11"
    "make >=4"
    # Regenerates the function descriptions (`pari.desc`, read by gp2c) and
    # the help chapter `gphelp` reads.
    "perl >=5"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # The hand-written `Configure` and the generated makefiles.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    "find"
    "head"
    "touch"
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # The GMP kernel, and gp's line editing (readline links ncurses).
    "gmp >=6"
    "readline >=8"
    "ncurses >=6"

  config:
    ## Build the POSIX-threads engine (`Configure --mt=pthread`), which
    ## `parapply`, `parfor` and the other `par*` functions use. On by
    ## default, as Nixpkgs' `withThread`. The library is then named
    ## `libpari-gmp-tls`; `libpari.so` points at it either way.
    threads: bool = true

  executable gp:
    discard

  library libPari:
    discard

  build:
    setCurrentOwningPackageOverride("pariSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureScriptName = "Configure",
        configureOptions = pariConfigureOptions(pariThreadsRequested()),
        makeVars = @PariMakeVars,
        postConfigureCommands = @[PariKernelCheck, PariReadlineCheck])
      discard pkg.executable("gp")
      discard pkg.library("libPari")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `gp` and `libpari` link libgmp, libreadline and the terminfo library.
    "gmp >=6"
    "readline >=8"
    "ncurses >=6"
