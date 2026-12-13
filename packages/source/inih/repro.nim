## inih, the small INI-file parser library, from its upstream tag archive.
##
## wob, the Wayland overlay bar, reads its configuration file through inih
## (`dependency('inih')`); the library is here as that build dependency.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive. Its SHA-256 was computed over bytes downloaded from
## Fedora's source mirror, whose recorded SHA-512 for the same
## `inih-r63.tar.gz` they match; Homebrew records the same SHA-256 for this
## URL.
##
## Build status: built in the cloud sandbox (V2), in path mode with meson
## from its release tarball; `pkg-config --modversion inih` reports 63.
##
## The Meson options follow the distributions: a shared library
## (`default_library=shared`, as Fedora and Arch build it) and no test
## programs. `distro_install` (the default) installs `libinih.so`, `ini.h`
## and `inih.pc`; the C++ `INIReader` wrapper stays on, as in nixpkgs
## (pkgs/by-name/in/inih), which builds the upstream defaults.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  InihVersion* = "63"
  InihSourceUrl* =
    "https://github.com/benhoyt/inih/archive/refs/tags/r" & InihVersion &
      ".tar.gz"
  InihSourceHash* =
    "5d7967de62c5bfdc4f9f5ab06ce44c9e498bae021c7dac5792c0696e76aa9963"
  InihSourceRepository* = "https://github.com/benhoyt/inih"
  InihConfigureOptions* = [
    "default_library=shared",
    "distro_install=true",
    "tests=false",
  ]
  InihNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "python3",
    "gcc >=11",
  ]

package inihSource:
  versions:
    "63":
      sourceRevision = "r" & InihVersion
      sourceUrl = InihSourceUrl
      sourceRepository = InihSourceRepository

  fetch:
    url: InihSourceUrl
    sha256: InihSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    ## Meson is a Python program; its tarball realization runs
    ## `meson.py` through the `python3` on PATH, and setup fails with exit
    ## 127 without one.
    "python3"
    ## C for `libinih`, C++ for the `INIReader` wrapper.
    "gcc >=11"

  config:
    discard

  library libinih:
    ## `libinih.so.0`, `ini.h` and `inih.pc`.
    discard

  library libINIReader:
    ## `libINIReader.so.0`, `INIReader.h` and `INIReader.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("inihSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @InihConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.library("libinih")
      discard pkg.library("libINIReader")
    finally:
      clearCurrentOwningPackageOverride()
