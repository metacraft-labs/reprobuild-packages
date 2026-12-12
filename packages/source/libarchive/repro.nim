## Source-from-tarball libarchive 3.7.7 recipe.
##
## Required by gnome-autoar (consumed by nautilus).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibarchiveVersion* = "3.7.7"
  LibarchiveSourceUrl* =
    "https://github.com/libarchive/libarchive/releases/download/v" &
      LibarchiveVersion & "/libarchive-" & LibarchiveVersion & ".tar.xz"
  LibarchiveSourceHash* =
    "879acd83c3399c7caaee73fe5f7418e06087ab2aaf40af3e99b9e29beb29faee"
  LibarchiveSourceRepository* = "https://github.com/libarchive/libarchive"
  LibarchiveBuildDir* = ".repro/build/libarchive"
  LibarchiveCacheVars* = [
    "CMAKE_POLICY_VERSION_MINIMUM=3.5",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=ON",
    "ENABLE_WERROR=OFF",
    "ENABLE_TEST=OFF",
    "ENABLE_TAR=OFF",
    "ENABLE_CPIO=OFF",
    "ENABLE_CAT=OFF",
    "ENABLE_UNZIP=OFF",
    "ENABLE_ACL=OFF",
    "ENABLE_XATTR=OFF",
    "ENABLE_CNG=OFF",
    "ENABLE_LIBB2=OFF",
    "ENABLE_LZO=OFF",
    "ENABLE_EXPAT=OFF",
    "ENABLE_PCREPOSIX=OFF",
    "ENABLE_PCRE2POSIX=OFF",
    "ENABLE_ZLIB=ON",
    "ENABLE_BZip2=ON",
    "ENABLE_LZMA=ON",
    "ENABLE_ZSTD=ON",
    "ENABLE_LZ4=ON",
    "ENABLE_OPENSSL=ON",
    "ENABLE_LIBXML2=ON",
  ]

package libarchiveSource:
  versions:
    "3.7.7":
      sourceRevision = "v" & LibarchiveVersion
      sourceUrl = LibarchiveSourceUrl
      sourceRepository = LibarchiveSourceRepository

  fetch:
    url: LibarchiveSourceUrl
    sha256: LibarchiveSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.18"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"

  buildDeps:
    "zlib"
    "bzip2"
    "xz"
    "zstd"
    "lz4 >=1.9"
    "openssl"
    "libxml2"

  config:
    discard

  library libArchive:
    discard

  build:
    setCurrentOwningPackageOverride("libarchiveSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = LibarchiveBuildDir,
        generator = "Ninja",
        cacheVars = @LibarchiveCacheVars)
      discard pkg.library("libArchive")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib"
    "bzip2"
    "xz"
    "zstd"
    "lz4 >=1.9"
    "openssl"
    "libxml2"
