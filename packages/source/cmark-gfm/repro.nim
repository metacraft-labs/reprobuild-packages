## cmark-gfm, GitHub's fork of cmark with the GitHub Flavored Markdown
## extensions, from the upstream release.
##
## `libcmark-gfm` is cmark's parser and renderers; `libcmark-gfm-extensions`
## adds the GFM syntax extensions (tables, strikethrough, autolinks, task
## lists and the tag filter); the `cmark-gfm` command turns them on with
## `-e <extension>`.
##
## Source: GitHub's archive of the `0.29.0.gfm.14` tag (upstream attaches no
## release assets and publishes no checksum). The SHA-256 below was
## computed over the bytes of that archive as Void Linux's source mirror
## keeps it (`sources.voidlinux.org/cmark-gfm-0.29.0.gfm.14/`, downloaded by
## the recipe author). It equals the checksum Void's `cmark-gfm` template
## and Homebrew's `cmark-gfm` formula both pin for the GitHub archive of
## this tag.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with GCC 15.2, CMake 4.1 and Ninja 1.13 installed
## `cmark-gfm`, whose `--version` reports 0.29.0.gfm.14, and it rendered a
## test document with the expected headings.
##
## CMake options follow nixpkgs (`pkgs/by-name/cm/cmark-gfm`, still at
## gfm.13), which passes none: the shared and the static libraries are both
## built and the command links the shared ones. nixpkgs patches gfm.13's
## `cmake_minimum_required(VERSION 3.0)` for CMake 4; gfm.14 already says
## 3.5, which CMake 4 accepts, so no patch is needed. nixpkgs runs the test
## suite, which needs Python; the build here has no check step, so
## `CMARK_TESTS` is off. Upstream sets no install RPATH, so the build-tree
## RPATH CMake would strip at install time is never linked in
## (`CMAKE_BUILD_WITH_INSTALL_RPATH`, as in the clingo recipe). Spack has no
## cmark-gfm package and nixpkgs no override arguments, so the recipe
## offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CmarkGfmVersion* = "0.29.0.gfm.14"
  CmarkGfmSourceUrl* =
    "https://github.com/github/cmark-gfm/archive/refs/tags/" &
    CmarkGfmVersion & ".tar.gz"
  CmarkGfmSourceHash* =
    "1c1acf50c5e9939e170b6e017ec06fcf94abeb383670b819d091a285b7ba11fe"
  CmarkGfmSourceRepository* = "https://github.com/github/cmark-gfm"
  CmarkGfmCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMARK_TESTS=OFF",
    "CMARK_SHARED=ON",
    "CMARK_STATIC=ON",
    "CMAKE_BUILD_WITH_INSTALL_RPATH=ON",
  ]
  CmarkGfmNativeBuildDeps* = [
    "cmake >=3.5",
    "ninja >=1.10",
    "gcc >=11",
  ]

package cmarkGfmSource:
  versions:
    "0.29.0.gfm.14":
      sourceRevision = CmarkGfmVersion
      sourceUrl = CmarkGfmSourceUrl
      sourceRepository = CmarkGfmSourceRepository

  fetch:
    url: CmarkGfmSourceUrl
    sha256: CmarkGfmSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `cmake_minimum_required(VERSION 3.5)`.
    "cmake >=3.5"
    "ninja >=1.10"
    ## `project()` enables C++ by default, so configuring needs the C++
    ## compiler too; the `gcc` identity provides both.
    "gcc >=11"

  buildDeps:
    ## libc only.
    discard

  config:
    discard

  library libCmarkGfm:
    ## `libcmark-gfm.so.0.29.0.gfm.14` and `libcmark-gfm.a`, the headers
    ## `cmark-gfm.h`, `cmark-gfm-extension_api.h`, `cmark-gfm_export.h` and
    ## `cmark-gfm_version.h`, and `libcmark-gfm.pc`.
    discard

  library libCmarkGfmExtensions:
    ## `libcmark-gfm-extensions.so.0.29.0.gfm.14` and its static archive,
    ## and `cmark-gfm-core-extensions.h`; upstream installs no pkg-config
    ## file for it.
    discard

  executable `cmark-gfm`:
    ## Renders GitHub Flavored Markdown (`-e table -e strikethrough ...`).
    discard

  build:
    setCurrentOwningPackageOverride("cmarkGfmSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @CmarkGfmCacheVars)
      discard pkg.library("libCmarkGfm")
      discard pkg.library("libCmarkGfmExtensions")
      discard pkg.executable("cmark-gfm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
