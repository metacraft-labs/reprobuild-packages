## libsass built from its upstream tagged source.
##
## LibSass is the C/C++ implementation of the Sass stylesheet compiler, as a
## shared library: `libsass.so.1`, `sass.h` and `sass/*.h`, and `libsass.pc`.
## The `sassc` command-line compiler is built on it, and GTK themes written in
## the older (pre-module) Sass dialect compile their stylesheets with it.
##
## ## Version and digest
##
## 3.6.6, the last release. Upstream has declared LibSass end of life in
## favour of Dart Sass and archived the repository, so no later release will
## come. It publishes tags only, so the fetch pins the GitHub tag archive.
##
## sha256 = 11f0bb3709a4f20285507419d7618f3877a425c0131ea8df40fe6196129df15d
## (computed over the downloaded bytes of the same tag archive in Fedora's
##  source cache, which match the SHA512 Fedora's `sources` file records for
##  `libsass-3.6.6.tar.gz`; `git archive --prefix=libsass-3.6.6/ 3.6.6 |
##  gzip -n` over the upstream tag reproduces the same bytes.)
##
## Built in the cloud sandbox (V2, partial): a path-mode `repro build`
## configured and compiled it, and the compiled library reported 3.6.6
## through `libsass_version()` and `pkg-config --modversion`; the engine
## stopped before the install step, so the install tree was not checked.
##
## ## Build shape
##
## Autotools. The tag ships no `configure`, so the recipe regenerates it
## with `autoreconf -fi`. `configure.ac` takes the package version from
## `version.sh` when autoconf runs: `$LIBSASS_VERSION`, else `git describe`
## (which would read an enclosing checkout's tags), else `VERSION`, else
## "na". `LIBSASS_VERSION` is therefore set for the step that runs
## autoreconf, and the version lands in `libsass.pc` and `sass/version.h`.
## The plain `Makefile` upstream also ships is not used: it builds an
## unversioned `libsass.so` and installs no pkg-config file.
##
## `configure` writes `GNUmakefile` (automake's output name in this
## project), not `Makefile`; GNU make reads it first. The build runs in the
## source tree, as nixpkgs and Fedora build it: upstream compiles against
## the source tree's headers only, so in a separate build directory the
## version header the tag ships (`include/sass/version.h`, "[NA]") would be
## compiled in instead of the one `configure` generates.
##
## Prior art: nixpkgs `pkgs/by-name/li/libsass/package.nix` (autoreconfHook,
## no configure flags; it exports `LIBSASS_VERSION` in `preConfigure`, which
## runs after autoreconf, so its build reports version "na"). Fedora's spec
## exports it before `autoreconf` and configures with `--disable-static`,
## which this recipe follows. Spack has no libsass. Neither exposes options.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibsassVersion* = "3.6.6"
  LibsassSourceUrl* =
    "https://github.com/sass/libsass/archive/refs/tags/" & LibsassVersion &
      ".tar.gz"
  LibsassSourceHash* =
    "11f0bb3709a4f20285507419d7618f3877a425c0131ea8df40fe6196129df15d"
  LibsassSourceRepository* = "https://github.com/sass/libsass"
  LibsassConfigureOptions* = [
    "--disable-static",
    "--enable-shared",
    "--disable-tests",
  ]
  LibsassEnv* = [("LIBSASS_VERSION", LibsassVersion)]
  LibsassNativeBuildDeps* = [
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
  ]

package libsassSource:
  versions:
    "3.6.6":
      sourceRevision = LibsassVersion
      sourceUrl = LibsassSourceUrl
      sourceRepository = LibsassSourceRepository

  fetch:
    url: LibsassSourceUrl
    sha256: LibsassSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `autoreconf -fi` regenerates `configure` and the libtool scripts;
    ## the tag ships neither.
    "autoconf"
    "automake"
    "libtool"
    "m4"
    "make"
    ## C++11.
    "gcc >=11"

  buildDeps:
    discard

  config:
    discard

  library libsass:
    ## `libsass.so.1`, its headers and `libsass.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libsassSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = @LibsassConfigureOptions,
        patchHardcodedFile = true,
        extraEnv = @LibsassEnv,
        configureOutputFiles = @["GNUmakefile"])
      discard pkg.library("libsass")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
