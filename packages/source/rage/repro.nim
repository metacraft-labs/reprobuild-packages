## `rage` from source: the Rust implementation of the age format.
##
## Two commands from one crate: `rage` (encrypt and decrypt) and
## `rage-keygen`. `rage-mount`, the third binary, needs the `mount` feature
## and FUSE, and is not built (see "Features").
##
## ## What the version pins, and where the digest comes from
##
## 0.13.0, the same version `packages/interfaces/rage` fetches as a release
## binary: an alternative realization of one package, not a second package.
## The source is the crates.io release. Its SHA-256 is the checksum the
## crates.io index publishes for `rage` 0.13.0, and matches the bytes
## downloaded on 2026-12-10. The crate declares `rust-version = "1.87"`,
## which the catalog's Rust 1.94 satisfies.
##
## ## Features
##
## Upstream's default feature set, `ssh` (SSH keys as recipients and
## identities), and nothing else, as Nixpkgs (`pkgs/by-name/ra/rage`)
## builds it: it sets neither `buildFeatures` nor
## `buildNoDefaultFeatures`. `mount` would add `rage-mount` and with it the
## FUSE, `zip` and `zstd-sys` crates, the last of which compiles C. No
## Spack package exists to compare with.
##
## With the default features the closure compiles no C: the `*-sys` and
## `cc`-using crates in `Cargo.lock` are reached only through `mount`, a
## development dependency, or another platform. A C compiler is still
## declared, because rustc links the executable through `cc`.
##
## Upstream's `build.rs` writes completions and localized manpages into
## Cargo's `OUT_DIR` (or `RAGE_ASSETS_DIR`); `cargo install` installs the
## binaries only, so this recipe publishes the two commands.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `Cargo.lock` inside the published crate (294 besides `rage` itself),
## generated with `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`.
## The build is `--locked --offline`.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10, on Linux
## x86_64 with the host's Rust toolchain (`--tool-provisioning=path`), all
## 294 crates vendored and compiled offline. `rage --version` reports
## `rage 0.13.0`, and a file encrypted to a fresh `rage-keygen` recipient
## decrypted back to the same bytes.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RageVersion* = "0.13.0"
  RageCrateSha256* =
    "60109f395462d974dc4e538b4379b038126bd636d58834491a966295e66d1eda"

package rageSource:
  versions:
    "0.13.0":
      sourceRevision = "v" & RageVersion
      sourceUrl = "https://static.crates.io/crates/rage/rage-" &
        RageVersion & ".crate"
      sourceRepository = "https://github.com/str4d/rage.git"

  fetch:
    url: "https://static.crates.io/crates/rage/rage-0.13.0.crate"
    sha256: "60109f395462d974dc4e538b4379b038126bd636d58834491a966295e66d1eda"
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable rage:
    discard

  executable `rage-keygen`:
    discard

  build:
    setCurrentOwningPackageOverride("rageSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("rage")
      discard pkg.executable("rage-keygen")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
