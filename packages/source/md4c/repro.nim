## md4c, the fast Markdown parser in C, from the upstream release.
##
## `libmd4c` is a CommonMark-compliant push parser (one source file, no
## dependencies beyond libc) with optional extensions (tables,
## strikethrough, task lists, permissive autolinks, footnotes and more);
## `libmd4c-html` renders its events as HTML, and the `md2html` command
## does that from the command line. Qt's Markdown support is built on it.
##
## Source: GitHub's archive of the `v0.6.0` tag (upstream attaches no
## release assets and publishes no checksum). The SHA-256 below was
## computed over the bytes of that archive as Gentoo's distfiles mirror
## keeps it (`distfiles.gentoo.org/distfiles/32/md4c-0.6.0.tar.gz`,
## downloaded by the recipe author). It equals the SHA-256 Homebrew's
## `md4c` formula and FreeBSD's `textproc/md4c` port both pin for the
## GitHub archive of this tag, and the bytes match the SHA-512 Fedora's
## `md4c` package records for it.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with GCC 15.2, CMake 4.1 and Ninja 1.13 installed
## `md2html`, whose `--version` reports 0.6.0, and it rendered a test
## document with the expected headings.
##
## nixpkgs (`pkgs/by-name/md/md4c`, still at 0.5.3) passes no CMake options,
## so upstream's defaults hold: shared libraries, the HTML renderer and
## `md2html` with its man page. The recipe spells those three out
## (`BUILD_SHARED_LIBS`, `BUILD_HTML_LIBRARY`, `BUILD_MD2HTML_EXECUTABLE`),
## because upstream derives the last one from `PROJECT_IS_TOP_LEVEL`, and
## sets `CMAKE_INSTALL_LIBDIR=lib` so `GNUInstallDirs` never picks `lib64`.
## The tests are not built by CMake at all
## (they are Python scripts nixpkgs does not run either). The binaries are
## linked with their install RPATH from the start, so no build-tree RPATH
## stays behind in them (`CMAKE_BUILD_WITH_INSTALL_RPATH`, as in the clingo
## recipe). Spack has no md4c package and nixpkgs no override arguments,
## so the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Md4cVersion* = "0.6.0"
  Md4cSourceUrl* =
    "https://github.com/mity/md4c/archive/refs/tags/v" & Md4cVersion &
    ".tar.gz"
  Md4cSourceHash* =
    "4d151298125a81da3b2efa2e0eed8bdb7a9318569804e4fa4d7a2375ab83ef70"
  Md4cSourceRepository* = "https://github.com/mity/md4c"
  Md4cCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=ON",
    "BUILD_HTML_LIBRARY=ON",
    "BUILD_MD2HTML_EXECUTABLE=ON",
    "CMAKE_BUILD_WITH_INSTALL_RPATH=ON",
  ]
  Md4cNativeBuildDeps* = [
    "cmake >=3.14",
    "ninja >=1.10",
    "gcc >=11",
  ]

package md4cSource:
  versions:
    "0.6.0":
      sourceRevision = "v" & Md4cVersion
      sourceUrl = Md4cSourceUrl
      sourceRepository = Md4cSourceRepository

  fetch:
    url: Md4cSourceUrl
    sha256: Md4cSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `cmake_minimum_required(VERSION 3.14)`.
    "cmake >=3.14"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## libc only.
    discard

  config:
    discard

  library libMd4c:
    ## `libmd4c.so.0`, `md4c.h`, `md4c.pc` and the `md4c` CMake package.
    discard

  library libMd4cHtml:
    ## `libmd4c-html.so.0`, `md4c-html.h` and `md4c-html.pc`.
    discard

  executable md2html:
    ## Converts Markdown to HTML; `--github` turns on the GFM extensions.
    discard

  build:
    setCurrentOwningPackageOverride("md4cSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Md4cCacheVars)
      discard pkg.library("libMd4c")
      discard pkg.library("libMd4cHtml")
      discard pkg.executable("md2html")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
