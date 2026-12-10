## bzip3 built from its upstream release tarball.
##
## bzip3 is a block-sorting compressor (Burrows-Wheeler transform, LZP and a
## context-mixing entropy coder) meant as a stronger successor to bzip2. One
## autotools build gives the `bzip3` command, its `bunzip3`, `bz3cat`,
## `bz3grep`, `bz3less`, `bz3more` and `bz3most` wrappers, and the
## `libbzip3` library with `libbz3.h` and `bzip3.pc`.
##
## Source: the release tarball upstream attaches to its 1.5.5 GitHub release.
## It ships a generated `configure`, so no autoreconf runs. Upstream publishes
## no checksum for it; the SHA-256 is of the bytes downloaded from that URL
## (2026-12-10).
##
## Built in the cloud sandbox (V2): `repro build packages/source/bzip3
## --tool-provisioning=path`, then `bzip3 --version` and
## `pkg-config --modversion bzip3`.
##
## Prior art: nixpkgs `pkgs/by-name/bz/bzip3/package.nix` (1.5.5) builds the
## GitHub tag archive, which has no `configure`, so it runs autoreconf; this
## recipe builds the release tarball instead. nixpkgs configures with
## `--disable-arch-native`, and on Darwin also
## `--disable-link-time-optimization`; this recipe passes the same. Without
## the first, configure adds `-march=native -mtune=native`, so the library
## would only run on CPUs like the build host's. Spack has no bzip3 package.
## Neither offers an option beyond those flags, so this recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Bzip3Version* = "1.5.5"
  Bzip3SourceRepository* = "https://github.com/iczelia/bzip3"
  Bzip3SourceUrl* =
    Bzip3SourceRepository & "/releases/download/" & Bzip3Version &
      "/bzip3-" & Bzip3Version & ".tar.xz"
  Bzip3SourceHash* =
    "dc4e30d4581e5b2c46ed32f4320f03ba21474afc1e89e24dda3879307a61b010"

proc bzip3ConfigureOptions*(): seq[string] =
  ## Portable code: no `-march=native`, as nixpkgs builds it.
  result = @["--disable-arch-native"]
  when defined(macosx):
    # nixpkgs: the LTO build fails with Apple's toolchain.
    result.add("--disable-link-time-optimization")

package bzip3Source:
  versions:
    "1.5.5":
      sourceRevision = Bzip3Version
      sourceUrl = Bzip3SourceUrl
      sourceRepository = Bzip3SourceRepository

  fetch:
    url: Bzip3SourceUrl
    sha256: Bzip3SourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `PKG_PROG_PKG_CONFIG` and `PKG_INSTALLDIR` in configure.ac.
    "pkg-config"
    ## Run by the generated configure and libtool.
    "awk"
    "sed"
    "grep"
    "cmp"
    "diff"
    ## The install mirror points `bzip3` at the `libbzip3` beside it.
    "patchelf"

  config:
    discard

  executable bzip3:
    ## `bin/bzip3`, with the shell wrappers installed beside it.
    discard

  library libbzip3:
    ## `libbzip3.so`, `include/libbz3.h` and `lib/pkgconfig/bzip3.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("bzip3Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src", configureOptions = bzip3ConfigureOptions())
      discard pkg.executable("bzip3")
      discard pkg.library("libbzip3")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
