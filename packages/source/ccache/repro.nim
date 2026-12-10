## ccache 4.14.4 built from its upstream release archive.
##
## ccache is the compiler cache: it wraps a C/C++ compiler and serves a
## previous result when the same compilation comes round again.
##
## Source: the release archive upstream attached to its `v4.14.4` GitHub
## release. Upstream signs its release archives with minisign and publishes
## no checksum file. The SHA-256 below was computed over bytes we downloaded
## from that URL, after the archive's minisign signature verified against
## the public key upstream publishes on ccache.dev. Fedora's SHA-512 for the
## same file matches too.
##
## Build: CMake, Release. zstd and xxhash come from the catalog; ccache
## 4.14 bundles neither. `DEPS=LOCAL` turns a missing dependency into a
## configure error instead of a download. blake3, fmt, tl-expected and
## cpp-httplib are ccache's bundled copies, forced so that a copy on the
## build host cannot be picked up instead. Remote storage: HTTP (plain HTTP
## through the bundled cpp-httplib, upstream's default) is on. Redis is
## off: it needs hiredis, which the catalog does not package, so Spack's
## `redis` variant (on by default there) is not offered as a configurable.
## Tests and the asciidoctor-built documentation are off, as in Spack.
## Developer mode, which upstream turns on when a `CI` variable is set, is
## forced off.
##
## The system configuration file is `/etc/ccache.conf` and helper programs
## are searched under `/usr/libexec`, the locations a `/usr` install uses.
## Without those two settings ccache would compile in its staging install
## prefix, a path inside the build tree.
##
## Status: built in the cloud sandbox (V2); smoke-tested by compiling a file
## twice, the second time a direct-mode cache hit.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CcacheVersion* = "4.14.4"
  CcacheSourceRepository* = "https://github.com/ccache/ccache"
  CcacheSourceUrl* =
    CcacheSourceRepository & "/releases/download/v" & CcacheVersion &
      "/ccache-" & CcacheVersion & ".tar.gz"
  CcacheSourceHash* =
    "8363eae5113ba3d11671fc71ef12f80bcd4c7fa68b5caf9a3ac184f8b9c03da1"
  CcacheCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    # Upstream turns developer mode (Debug, -Werror, a linker probe) on
    # whenever a `CI` environment variable is set.
    "CCACHE_DEV_MODE=OFF",
    # A dependency that is not found locally is an error, never a download.
    "DEPS=LOCAL",
    "ENABLE_TESTING=OFF",
    "ENABLE_DOCUMENTATION=OFF",
    "REDIS_STORAGE_BACKEND=OFF",
    "HTTP_STORAGE_BACKEND=ON",
    "STATIC_LINK=OFF",
    "DEP_BLAKE3=BUNDLED",
    "DEP_FMT=BUNDLED",
    "DEP_TLEXPECTED=BUNDLED",
    "DEP_CPPHTTPLIB=BUNDLED",
    "CMAKE_INSTALL_SYSCONFDIR=/etc",
    "CMAKE_INSTALL_LIBEXECDIR=/usr/libexec",
  ]
  CcacheNativeBuildDeps* = [
    "cmake >=3.18",
    "ninja >=1.10",
    "gcc >=11",
  ]
  CcacheBuildDeps* = [
    "zstd",
    "xxhash",
  ]

package ccacheSource:
  versions:
    "4.14.4":
      sourceRevision = "v4.14.4"
      sourceUrl = CcacheSourceUrl
      sourceRepository = CcacheSourceRepository

  fetch:
    url: CcacheSourceUrl
    sha256: CcacheSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.18"
    "ninja >=1.10"
    ## C++20; ccache refuses GCC older than 10.
    "gcc >=11"

  buildDeps:
    ## zstd >= 1.3.4 and xxhash >= 0.8.0, found by ccache's own Find modules.
    "zstd"
    "xxhash"

  config:
    discard

  executable ccache:
    discard

  build:
    setCurrentOwningPackageOverride("ccacheSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @CcacheCacheVars)
      discard pkg.executable("ccache")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zstd"
    "xxhash"
