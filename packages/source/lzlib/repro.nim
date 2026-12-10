## lzlib, the lzip compression library, built from the upstream release
## source distribution.
##
## Release: lzlib 1.16 (files dated 2026-03-11, announced 2026-03-13), the
## latest stable release.
## Digest: the SHA-256 upstream publishes in the release announcement,
## https://lists.nongnu.org/archive/html/lzip-bug/2026-03/msg00002.html
## ("The sha256sums are: ..."). The bytes downloaded from `LzlibSourceUrl`
## match it and verify against upstream's detached signature (key
## 1E5A EE0B 18C0 DEB4 5D64 AA03 25B6 2C98 2150 1AA0).
## Build: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build packages/source/lzlib --tool-provisioning=path` (reprobuild
## 0.2.38, GCC 15.2.0, glibc 2.42). A program linked against the installed
## `liblz.so.1` reports `LZ_version()` 1.16 and API version 1016.
##
## Prior art: Nixpkgs `pkgs/by-name/lz/lzlib/package.nix` runs configure
## with `--enable-shared`, so `liblz.so.1` is installed beside `liblz.a`.
## Spack has no lzlib package. The recipe follows Nixpkgs, with three
## differences:
## - It fetches upstream's `.tar.gz` instead of the `.tar.lz`. Both hold the
##   same tar stream, and the `.tar.gz` needs neither lzip nor texinfo to
##   unpack.
## - It passes `--disable-ldconfig`, as Debian does with
##   `LDCONFIG=/bin/true`, so the install never runs the build machine's
##   `/sbin/ldconfig`.
## - It deletes `share/info/dir`, which `install-info` writes only when the
##   build machine happens to have it. Debian deletes it too.
## Nixpkgs exposes no option for lzlib, so the recipe declares none. The
## `minilzip` example program (`make bin`) is not built, as in Nixpkgs.
##
## `configure` is upstream's hand-written script, not Autoconf. It ignores
## CC and CFLAGS from the environment and defaults to `gcc`. Upstream ships
## no pkg-config file; consumers find `lzlib.h` and `-llz` through the
## include and library search paths.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LzlibVersion* = "1.16"
  LzlibSourceUrl* =
    "https://download.savannah.gnu.org/releases/lzip/lzlib/lzlib-1.16.tar.gz"
  LzlibSourceSha256* =
    "203228de911780309dad6813e51541d7ea89469784f01cb661edba080ff1b038"
  LzlibSourceRepository* = "https://www.nongnu.org/lzip/lzlib.html"
    ## Upstream keeps no public version control; the homepage links the
    ## release directory.
  LzlibConfigureOptions* = ["--enable-shared", "--disable-ldconfig"]
  LzlibInfoDirCleanup* =
    "rm -f \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/info/dir\""

package lzlibSource:
  versions:
    "1.16":
      sourceRevision = LzlibVersion
      sourceUrl = LzlibSourceUrl
      sourceRepository = LzlibSourceRepository

  fetch:
    url: LzlibSourceUrl
    sha256: LzlibSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler, archiver and the release-tarball build driver.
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
    # Installation of the versioned shared object and its links.
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  library libLz:
    discard

  build:
    setCurrentOwningPackageOverride("lzlibSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LzlibConfigureOptions,
        postInstallCommands = @[LzlibInfoDirCleanup])
      discard pkg.library("libLz")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
