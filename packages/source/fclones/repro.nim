## `fclones` from source.
##
## The duplicate file finder, from its crates.io release. Built in the
## cloud sandbox (V2).
##
## ## What the pin is
##
## 0.35.0, the newest release (2025-03-03) and the version the pinned
## nixpkgs carries. The crate's SHA-256 is the `cksum` crates.io's index
## publishes for `fclones` 0.35.0, and the downloaded crate matches it. The
## crate carries a `Cargo.lock` (198 packages, lockfile version 3: upstream's
## workspace lock without its `gen-test-files` member), which the vendor
## manifest was generated from with `tools/cargo_vendor_manifest.nim`:
##
##     nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock \
##       packages/source/fclones/cargo-vendor.manifest
##
## ## What the build mirrors
##
## Upstream's release profile (`lto = true`, `panic = "abort"`) lives in the
## workspace root, which the crate does not carry. nixpkgs builds from the
## repository, so the profile applies there, and upstream's release binaries
## are built with it; the recipe restores it through cargo's
## `CARGO_PROFILE_RELEASE_*` variables. The crate's default features
## (`blake3`, `xxhash`, `sha2`, `sha3`: the optional `--hash-fn` choices) are
## built, as in nixpkgs. `blake3` compiles its SIMD assembly through the
## `cc` crate, and rustc links through `cc` on linux-gnu, so the recipe
## declares a C compiler. nixpkgs also installs shell completions generated
## by running the built binary (`fclones complete <shell>`); this recipe
## installs the binary only. Spack has no package for fclones.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FclonesVersion* = "0.35.0"
  FclonesCrateUrl* =
    "https://static.crates.io/crates/fclones/fclones-" & FclonesVersion &
      ".crate"
  FclonesCrateSha256* =
    "07c8826d548405e2704714794a9d4d556f6b07e90bab233e2f2bd06375a056b5"
  FclonesSourceRepository* = "https://github.com/pkolaczk/fclones.git"
  FclonesReleaseProfileEnv* = [
    ("CARGO_PROFILE_RELEASE_LTO", "true"),
    ("CARGO_PROFILE_RELEASE_PANIC", "abort"),
  ]

package fclonesSource:
  versions:
    "0.35.0":
      sourceRevision = "v" & FclonesVersion
      sourceUrl = FclonesCrateUrl
      sourceRepository = FclonesSourceRepository

  fetch:
    url: FclonesCrateUrl
    sha256: FclonesCrateSha256
    # A `.crate` wraps its tree in one `fclones-0.35.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The crate's `rust-version`.
    "cargo >=1.74"
    "rustc >=1.74"
    # `blake3` compiles its SIMD assembly through the `cc` crate, and rustc
    # links the executable through `cc` from PATH on linux-gnu.
    "gcc >=11"

  config:
    discard

  executable fclones:
    discard

  build:
    setCurrentOwningPackageOverride("fclonesSource")
    try:
      let pkg = cargo_package(extraEnv = @FclonesReleaseProfileEnv)
      discard pkg.executable("fclones")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
