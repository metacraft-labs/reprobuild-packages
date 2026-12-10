## lbzip2, the multi-threaded bzip2 compressor, built from the release
## source distribution.
##
## Release: lbzip2 2.5 (tag v2.5, 2014-03-26), the latest release. Upstream
## `master` has moved on to an unreleased CMake build without a version.
## Source: the `make dist` tarball `lbzip2-2.5.tar.bz2`, as Debian ships it.
## Upstream's download host, lbzip2.org, has expired and must not be used
## (upstream commit ce1a66c says the domain is no longer under the
## maintainers' control). Fedora's lookaside cache serves the same bytes as
## https://src.fedoraproject.org/repo/pkgs/lbzip2/lbzip2-2.5.tar.bz2/91d2d25798229cb34c1258ecee503fd4/lbzip2-2.5.tar.bz2.
## Digest: upstream never published a checksum or signature that can still
## be reached. The SHA-256 is of bytes downloaded for this recipe, and it
## equals the digest in Debian's signed `lbzip2_2.5-5.dsc`, Arch's
## `PKGBUILD`, and (as MD5) Fedora's `sources`.
## Build: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build packages/source/lbzip2 --tool-provisioning=path`
## (reprobuild 0.2.38, GCC 15.2.0 with its C23 default, glibc 2.42); the
## shipped gnulib needs only the `fseterr.c` fix below. `lbzip2 --version`
## reports 2.5, and round trips through `lbzcat` and `lbunzip2` are
## byte-identical.
##
## Prior art: Nixpkgs `pkgs/by-name/lb/lbzip2/package.nix` fetches the git
## tag instead, regenerates the build system with gnulib, autoconf and
## automake, and applies the GNULIB_XALLOC_DIE patch that the regeneration
## needs. The dist tarball already ships a generated `configure` and its
## bundled gnulib, so this recipe needs none of those tools and none of
## those patches. Spack has no lbzip2 package. Neither exposes an option,
## so the recipe declares none.
##
## One source fix, from gnulib upstream (Arch applies the same change):
## glibc 2.28 hid `_IO_ftrylockfile`, so the bundled `lib/fseterr.c` stops
## at its `#error` unless it also recognises glibc by `_IO_EOF_SEEN`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Lbzip2Version* = "2.5"
  Lbzip2SourceUrl* =
    "https://deb.debian.org/debian/pool/main/l/lbzip2/lbzip2_2.5.orig.tar.bz2"
  Lbzip2SourceSha256* =
    "eec4ff08376090494fa3710649b73e5412c3687b4b9b758c93f73aa7be27555b"
  Lbzip2SourceRepository* = "https://github.com/kjn/lbzip2"
  Lbzip2ConfigureOptions* = ["--disable-dependency-tracking"]
  Lbzip2FseterrFix* =
    "grep -q '^#if defined _IO_EOF_SEEN' src/lib/fseterr.c || " &
    "sed -i 's/^#if defined _IO_ftrylockfile || __GNU_LIBRARY__ == 1/" &
    "#if defined _IO_EOF_SEEN || defined _IO_ftrylockfile || " &
    "__GNU_LIBRARY__ == 1/' src/lib/fseterr.c"
    ## Idempotent: a configure rerun over an already patched tree changes
    ## nothing.
  Lbzip2Commands* = ["lbzip2", "lbunzip2", "lbzcat"]
    ## `make install` links `lbunzip2` and `lbzcat` to `lbzip2`, which
    ## picks its mode from the name it was run as.

package lbzip2Source:
  versions:
    "2.5":
      sourceRevision = "v" & Lbzip2Version
      sourceUrl = Lbzip2SourceUrl
      sourceRepository = Lbzip2SourceRepository

  fetch:
    url: Lbzip2SourceUrl
    sha256: Lbzip2SourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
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
    "bzip2"
    # Configure probes and the gnulib source fix.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    # The install hook's command links.
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable lbzip2:
    discard

  executable lbunzip2:
    discard

  executable lbzcat:
    discard

  build:
    setCurrentOwningPackageOverride("lbzip2Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @Lbzip2ConfigureOptions,
        srcPatches = @[Lbzip2FseterrFix])
      for command in Lbzip2Commands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
