## plzip, the parallel lzip compressor, built from the upstream release
## source distribution.
##
## Release: plzip 1.13 (files dated 2026-03-13, announced 2026-03-15), the
## latest stable release.
## Digest: the SHA-256 upstream publishes in the release announcement,
## https://lists.nongnu.org/archive/html/lzip-bug/2026-03/msg00003.html
## ("The sha256sums are: ..."). The bytes downloaded from `PlzipSourceUrl`
## match it and verify against upstream's detached signature (key
## 1E5A EE0B 18C0 DEB4 5D64 AA03 25B6 2C98 2150 1AA0).
## Build: built in the cloud sandbox (V2) on 2026-12-10, after the lzlib
## recipe, with `repro build packages/source/plzip --tool-provisioning=path
## --tool-provisioning-for=lzlib=from-source` (reprobuild 0.2.38, GCC
## 15.2.0, glibc 2.42): path mode takes a library only from an
## environment prefix, so lzlib comes from this catalog's recipe.
## `plzip --version` reports 1.13 using lzlib 1.16, and a compress and
## decompress round trip is byte-identical.
##
## Prior art: Nixpkgs `pkgs/by-name/pl/plzip/package.nix` builds against
## lzlib with a parallel make. Spack has no plzip package. The recipe
## follows Nixpkgs, but fetches upstream's `.tar.gz` instead of the
## `.tar.lz` (the same tar stream, unpacked without lzip) and deletes
## `share/info/dir`, which `install-info` writes only when the build machine
## has it. Nixpkgs exposes no option for plzip, so the recipe declares none.
##
## `configure` is upstream's hand-written script. It links `-llz -lpthread`
## and finds `lzlib.h` and `liblz` through the compiler's search paths, which
## the catalog's lzlib provides. plzip needs lzlib 1.0 or later; 1.12 or
## later enables every feature (`LZ_API_VERSION >= 1012`).
##
## The GCC build is unaffected by the clang 19 and 20 miscompilation reported
## against 1.13 (lzip-bug 2026-11), which breaks decompression from standard
## input.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PlzipVersion* = "1.13"
  PlzipSourceUrl* =
    "https://download.savannah.gnu.org/releases/lzip/plzip/plzip-1.13.tar.gz"
  PlzipSourceSha256* =
    "64d49dde20daa5fdff2b3ff28e3348082de10dd54eb10df6da7d1bc6c7a6db64"
  PlzipSourceRepository* = "https://www.nongnu.org/lzip/plzip.html"
    ## Upstream keeps no public version control; the homepage links the
    ## release directory.
  PlzipLibraryDeps* = ["lzlib >=1.12"]
  PlzipInfoDirCleanup* =
    "rm -f \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/info/dir\""

package plzipSource:
  versions:
    "1.13":
      sourceRevision = PlzipVersion
      sourceUrl = PlzipSourceUrl
      sourceRepository = PlzipSourceRepository

  fetch:
    url: PlzipSourceUrl
    sha256: PlzipSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C++ compiler and the release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # The hand-written configure script.
    "sed"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # liblz and lzlib.h; 1.12 or later enables every plzip feature.
    "lzlib >=1.12"

  config:
    discard

  executable plzip:
    discard

  build:
    setCurrentOwningPackageOverride("plzipSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        postInstallCommands = @[PlzipInfoDirCleanup])
      discard pkg.executable("plzip")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The binary links liblz.so.1.
    "lzlib >=1.12"
