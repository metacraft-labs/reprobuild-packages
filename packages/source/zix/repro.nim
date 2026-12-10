## Zix, the portable C data-structure and system library, from the upstream
## release.
##
## Zix provides the B-trees, hash tables, ring buffer, allocators,
## filesystem and threading wrappers that serd, sord, lilv and jalv build
## on (`zix-0`).
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL.
## nixpkgs fetches the git tag instead, so its hash is over a different
## object and cannot be compared.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## Meson options follow nixpkgs (`pkgs/by-name/zi/zix`): benchmarks and docs
## off. The tests are off as well; nixpkgs runs them, the build here has no
## check step. Threads and the POSIX filesystem calls stay on upstream's
## automatic detection, which finds both on Linux. Spack has no zix
## package. Upstream has no optional feature a consumer would choose, so
## the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ZixVersion* = "0.8.2"
  ZixSourceUrl* =
    "https://download.drobilla.net/zix-" & ZixVersion & ".tar.xz"
  ZixSourceHash* =
    "4c73aab0f8cbbfe56b00c8c6d648316021e699c5ae6cbf254391ef309047e67b"
  ZixSourceRepository* = "https://gitlab.com/drobilla/zix"
  ZixConfigureOptions* = [
    "benchmarks=disabled",
    "docs=disabled",
    "tests=disabled",
    "tests_cpp=disabled",
  ]
  ZixNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "python3",
  ]

package zixSource:
  versions:
    "0.8.2":
      sourceRevision = "v" & ZixVersion
      sourceUrl = ZixSourceUrl
      sourceRepository = ZixSourceRepository

  fetch:
    url: ZixSourceUrl
    sha256: ZixSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    "gcc >=11"
    ## Meson runs on it.
    "python3"

  buildDeps:
    ## libc (with its threads) only.
    discard

  config:
    discard

  library libZix:
    ## `libzix-0.so.0`, the headers under `include/zix-0/zix/` and
    ## `zix-0.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("zixSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @ZixConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.library("libZix")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
