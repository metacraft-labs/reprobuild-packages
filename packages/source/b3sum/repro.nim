## `b3sum` from source.
##
## The BLAKE3 checksum command, from its crates.io release. Built in the
## cloud sandbox (V2).
##
## It realizes the `b3sum` identity reprobuild's standard library declares
## (with a nixpkgs arm), which every from-source recipe uses to check its
## fetched archives; the catalog adds no second interface for it. Upstream
## also publishes a static Linux x86_64 binary for each release, which a
## provisioning arm on that identity could offer.
##
## ## What the pin is
##
## 1.8.9, the newest release (2026-12-01). It is newer than the 1.8.7 the
## pinned nixpkgs carries: 1.8.8 fixed the soundness of the AVX-512 extended
## output path and 1.8.9 fixed assembly overreads. The crate's SHA-256 is
## the `cksum` crates.io's index publishes for `b3sum` 1.8.9, and the
## downloaded crate matches it. The crate carries upstream's `Cargo.lock`
## (58 packages, lockfile version 4), which the vendor manifest was
## generated from with `tools/cargo_vendor_manifest.nim`:
##
##     nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock \
##       packages/source/b3sum/cargo-vendor.manifest
##
## ## What the closure compiles
##
## `blake3`'s build script compiles its SSE2, SSE4.1, AVX2 and AVX-512
## assembly (and the NEON C on aarch64) through the `cc` crate. With no
## usable C compiler it only warns and falls back to Rust intrinsics without
## AVX-512, so the recipe sets `BLAKE3_CI=1`, as upstream's release build
## does, which turns that warning into a build failure: a binary from this
## recipe always carries the assembly. The C compiler declared for it is
## also the driver `rustc` links through on linux-gnu.
##
## ## Options
##
## Like nixpkgs, the recipe builds the crate's default feature set, which is
## empty; `pure` (no C or assembly), `prefer_intrinsics` and `neon` stay
## off. Spack has no package for b3sum.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  B3sumVersion* = "1.8.9"
  B3sumCrateUrl* =
    "https://static.crates.io/crates/b3sum/b3sum-" & B3sumVersion & ".crate"
  B3sumCrateSha256* =
    "4390d6ecf45d88da35b574b7725112984949923908e783dcf2a26a9026b33746"
  B3sumSourceRepository* = "https://github.com/BLAKE3-team/BLAKE3.git"
  B3sumBuildEnv* = [("BLAKE3_CI", "1")]

package b3sumSource:
  versions:
    "1.8.9":
      sourceRevision = B3sumVersion
      sourceUrl = B3sumCrateUrl
      sourceRepository = B3sumSourceRepository

  fetch:
    url: B3sumCrateUrl
    sha256: B3sumCrateSha256
    # A `.crate` wraps its tree in one `b3sum-1.8.9/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # Edition 2024 needs cargo and rustc 1.85 or later.
    "cargo >=1.85"
    "rustc >=1.85"
    # `blake3` compiles its SIMD assembly through the `cc` crate, and rustc
    # links the executable through `cc` from PATH on linux-gnu.
    "gcc >=11"

  config:
    discard

  executable b3sum:
    discard

  build:
    setCurrentOwningPackageOverride("b3sumSource")
    try:
      let pkg = cargo_package(extraEnv = @B3sumBuildEnv)
      discard pkg.executable("b3sum")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
