## sassc built from its upstream tagged source.
##
## sassc is the command-line driver for LibSass: `sassc in.scss out.css`.
## GTK themes written in the older (pre-module) Sass dialect compile their
## stylesheets with it at build time. The `sassc` identity is the standard
## library's; this recipe is its source realization.
##
## ## Version and digest
##
## 3.6.2, the last release. Like LibSass, sassc is end of life upstream and
## its repository is archived. It publishes tags only, so the fetch pins the
## GitHub tag archive.
##
## sha256 = 608dc9002b45a91d11ed59e352469ecc05e4f58fc1259fc9a9f5b8f0f8348a03
## (computed over the downloaded bytes of the same tag archive in Fedora's
##  source cache, which match the SHA512 Fedora's `sources` file records for
##  `sassc-3.6.2.tar.gz`; `git archive --prefix=sassc-3.6.2/ 3.6.2 |
##  gzip -n` over the upstream tag reproduces the same bytes.)
##
## Not built (V1 only).
##
## ## Build shape
##
## Autotools, regenerated with `autoreconf -fi` (the tag ships no
## `configure`). The version comes from `version.sh` when autoconf runs, so
## `SASSC_VERSION` is set for that step, as for libsass. `configure` finds
## LibSass with `AC_CHECK_LIB([sass], ...)` and its headers through the
## compiler search paths the libsass build dependency provides; it does not
## use pkg-config. The plain `Makefile` upstream also ships builds a private
## copy of LibSass from a source checkout and is not used.
##
## `configure` writes `GNUmakefile` (automake's output name in this
## project), not `Makefile`; GNU make reads it first. The build runs in the
## source tree, as nixpkgs and Fedora build it: upstream compiles against
## the source tree's headers only, so in a separate build directory the
## version header the tag ships (`sassc_version.h`, "[NA]") would be
## compiled in instead of the one `configure` generates.
##
## Prior art: nixpkgs `pkgs/by-name/sa/sassc/package.nix` (autoreconfHook,
## libsass, `SASSC_VERSION` exported in `postPatch`, before autoreconf; no
## flags). Spack has no sassc. Neither exposes options.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SasscVersion* = "3.6.2"
  SasscSourceUrl* =
    "https://github.com/sass/sassc/archive/refs/tags/" & SasscVersion &
      ".tar.gz"
  SasscSourceHash* =
    "608dc9002b45a91d11ed59e352469ecc05e4f58fc1259fc9a9f5b8f0f8348a03"
  SasscSourceRepository* = "https://github.com/sass/sassc"
  SasscEnv* = [("SASSC_VERSION", SasscVersion)]
  SasscNativeBuildDeps* = [
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
  ]
  SasscBuildDeps* = [
    "libsass >=3.6",
  ]

package sasscSource:
  versions:
    "3.6.2":
      sourceRevision = SasscVersion
      sourceUrl = SasscSourceUrl
      sourceRepository = SasscSourceRepository

  fetch:
    url: SasscSourceUrl
    sha256: SasscSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `autoreconf -fi` regenerates `configure`; the tag ships none.
    "autoconf"
    "automake"
    "libtool"
    "m4"
    "make"
    "gcc >=11"

  buildDeps:
    ## `libsass.so.1` and `sass.h`, found by `AC_CHECK_LIB` and
    ## `AC_CHECK_HEADERS`.
    "libsass >=3.6"

  config:
    discard

  executable sassc:
    ## `bin/sassc`.
    discard

  build:
    setCurrentOwningPackageOverride("sasscSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        patchHardcodedFile = true,
        extraEnv = @SasscEnv,
        configureOutputFiles = @["GNUmakefile"])
      discard pkg.executable("sassc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libsass >=3.6"
