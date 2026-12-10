## cmark, the CommonMark reference implementation, from the upstream release.
##
## `libcmark` parses CommonMark into a node tree and renders it as HTML,
## XML, groff man, LaTeX or normalized CommonMark; the `cmark` command does
## the same from the command line. It is the library behind many other
## tools' Markdown support.
##
## Source: GitHub's archive of the `0.31.2` tag (upstream attaches no
## release assets and publishes no checksum). The SHA-256 below was
## computed over the bytes of that archive as Gentoo's distfiles mirror
## keeps it (`distfiles.gentoo.org/distfiles/13/cmark-0.31.2.tar.gz`,
## downloaded by the recipe author). It equals the SHA-256 Homebrew's
## `cmark` formula pins for the GitHub URL below, and the bytes match the
## BLAKE2B and SHA-512 in Gentoo's Manifest for the same archive.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with GCC 15.2, CMake 4.1 and Ninja 1.13 installed `cmark`,
## whose `--version` reports 0.31.2, and it rendered a test document with
## the expected headings.
##
## CMake options follow nixpkgs (`pkgs/by-name/cm/cmark`), which passes
## `-DCMARK_STATIC=OFF` so the executable links the shared library. 0.31
## replaced that option with the standard `BUILD_SHARED_LIBS` (the old one
## still works but warns), so this recipe sets `BUILD_SHARED_LIBS=ON`
## directly. nixpkgs runs the test suite, which needs Python; the build here
## has no check step, so `BUILD_TESTING` is off. As in the clingo recipe,
## the binaries are linked with their install RPATH from the start, so no
## build-tree RPATH padding stays behind in them. Spack
## (`builtin/packages/cmark`) declares no variants and no options, and
## nixpkgs no override arguments, so the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CmarkVersion* = "0.31.2"
  CmarkSourceUrl* =
    "https://github.com/commonmark/cmark/archive/refs/tags/" & CmarkVersion &
    ".tar.gz"
  CmarkSourceHash* =
    "f9bc5ca38bcb0b727f0056100fac4d743e768872e3bacec7746de28f5700d697"
  CmarkSourceRepository* = "https://github.com/commonmark/cmark"
  CmarkCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=ON",
    "BUILD_TESTING=OFF",
    "CMAKE_BUILD_WITH_INSTALL_RPATH=ON",
  ]
  CmarkNativeBuildDeps* = [
    "cmake >=3.14",
    "ninja >=1.10",
    "gcc >=11",
  ]

package cmarkSource:
  versions:
    "0.31.2":
      sourceRevision = CmarkVersion
      sourceUrl = CmarkSourceUrl
      sourceRepository = CmarkSourceRepository

  fetch:
    url: CmarkSourceUrl
    sha256: CmarkSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `cmake_minimum_required(VERSION 3.14)`.
    "cmake >=3.14"
    "ninja >=1.10"
    ## `project()` declares C and C++, so configuring needs the C++
    ## compiler too; the `gcc` identity provides both.
    "gcc >=11"

  buildDeps:
    ## libc only.
    discard

  config:
    discard

  library libCmark:
    ## `libcmark.so.0.31.2`, `cmark.h`, `cmark_export.h`, `cmark_version.h`,
    ## `libcmark.pc` and the `cmark` CMake package.
    discard

  executable cmark:
    ## Renders CommonMark (`--to html|xml|man|latex|commonmark`).
    discard

  build:
    setCurrentOwningPackageOverride("cmarkSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @CmarkCacheVars)
      discard pkg.library("libCmark")
      discard pkg.executable("cmark")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
