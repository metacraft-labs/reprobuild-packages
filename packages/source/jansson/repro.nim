## jansson built from its upstream release tarball.
##
## jansson is the C library for encoding, decoding and manipulating JSON
## data. ddcutil keeps its display cache in JSON through it.
##
## Source: the `jansson-2.15.1.tar.gz` asset of upstream's GitHub release.
## Upstream publishes a detached OpenPGP signature beside it and no checksum
## file, so the SHA-256 below was computed over the downloaded tarball
## (2026-12-10), after its signature verified against the maintainer's key
## (Petri Lehtinen, `B5D6953E6D5059ED7ADA0F2FD3657D24D058434C`).
##
## Build: upstream's CMake project, configured as Nixpkgs and Spack
## configure it. The `shared` option mirrors Spack's `shared` variant and
## Nixpkgs' `JANSSON_BUILD_SHARED_LIBS` flag, with the same default: on
## builds `libjansson.so`, off builds the static archive. As in Spack, the
## Sphinx documentation is off; the examples and the test suite are off too,
## so the build needs nothing beyond a C compiler.
##
## Built in the cloud sandbox (V2) on 2026-12-10, with `repro build` taking
## its tools from PATH: `pkg-config --modversion jansson` reports 2.15.1,
## and a program linked against the installed `libjansson.so.4` encodes and
## prints a JSON object.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JanssonVersion* = "2.15.1"
  JanssonSourceUrl* =
    "https://github.com/akheron/jansson/releases/download/v" &
      JanssonVersion & "/jansson-" & JanssonVersion & ".tar.gz"
  JanssonSourceHash* =
    "0c7114dc0b2d22a670724a1f95922029d7077c19dbf79a584cb8084d2f267f2f"
  JanssonSourceRepository* = "https://github.com/akheron/jansson"
  JanssonSharedConfigKey* = "package.janssonSource.shared"
    ## The key of the `shared` option the `config:` block declares.
  JanssonNativeBuildDeps* = [
    "cmake >=3.10",
    "ninja >=1.10",
    "gcc >=11",
  ]

func janssonCacheVars*(shared: bool): seq[string] =
  ## The CMake cache variables for one value of the `shared` option.
  @[
    "CMAKE_BUILD_TYPE=Release",
    "JANSSON_BUILD_SHARED_LIBS=" & (if shared: "ON" else: "OFF"),
    "JANSSON_BUILD_DOCS=OFF",
    "JANSSON_EXAMPLES=OFF",
    "JANSSON_WITHOUT_TESTS=ON",
  ]

proc janssonSharedRequested*(): bool =
  ## The `shared` option, `true` unless overridden.
  readConfigurable[bool](JanssonSharedConfigKey)

package janssonSource:
  versions:
    "2.15.1":
      sourceRevision = "v" & JanssonVersion
      sourceUrl = JanssonSourceUrl
      sourceRepository = JanssonSourceRepository

  fetch:
    url: JanssonSourceUrl
    sha256: JanssonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `CMakeLists.txt` requires CMake 3.10.
    "cmake >=3.10"
    "ninja >=1.10"
    ## jansson is plain C (`project(jansson C)`).
    "gcc >=11"

  config:
    ## Build the shared library (on) or the static archive (off).
    shared: bool = true

  library libjansson:
    ## `libjansson.so.4` (or `libjansson.a`), `jansson.h`,
    ## `jansson_config.h`, `jansson.pc` and the CMake package files.
    discard

  build:
    setCurrentOwningPackageOverride("janssonSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = janssonCacheVars(janssonSharedRequested()))
      discard pkg.library("libjansson")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
