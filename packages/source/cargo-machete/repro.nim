## `cargo-machete` from source.
##
## cargo-machete finds the dependencies a Rust project declares but never
## uses. The crate, the command and the package this recipe realizes
## (`packages/interfaces/cargo-machete`) are all `cargo-machete`; cargo
## runs it as `cargo machete`.
##
## ## What the version pins
##
## 0.10.1, the latest stable release (published 2026-11-16), the version
## whose upstream Linux binary the interface pins: an alternative
## realization of one package, not a second package. The `.crate` digest
## below is the checksum the crates.io index publishes for that release,
## and the archive downloaded on 2026-12-10 hashes to it.
##
## ## The toolchain
##
## The crate declares no `rust-version`, and its own code sets the floor:
## `src/discover_manifest.rs` calls `Path::is_empty`, stable since Rust
## 1.98.0, and rustc 1.97.0 rejects the crate (E0658, the unstable library
## feature `path_is_empty`). The closure asks for less: its highest
## `rust-version` is 1.91 (`cargo-platform` 0.3.3), and the crate is
## edition 2024 (Rust 1.85). 1.98 is the floor the recipe states.
##
## ## What the closure needs
##
## 79 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). For a gnu (or
## darwin, or msvc) target the closure is pure Rust: no crate compiles C,
## and there is no TLS or network crate at all. `gcc` is declared because
## rustc links the executable through `cc` on linux-gnu. The crate has no
## cargo features.
##
## The lock also pins `tikv-jemallocator` and `tikv-jemalloc-sys`, which
## upstream's manifest selects only for 64-bit musl targets (its own static
## release build); `cargo build` for any other target never compiles them.
## A musl build would compile jemalloc through its configure script and
## `make`, which this recipe does not declare.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/ca/cargo-machete/package.nix`) builds the default
## crate with no inputs, features or environment, as this recipe does.
## Spack has no cargo-machete package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.99.1 installed `cargo-machete`, and `cargo machete` answered
## `--help` and `--version` from the installed tree. On a sample crate that
## declares `serde` and never uses it, `cargo machete` named `serde` and
## exited 1.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoMacheteVersion* = "0.10.1"
  CargoMacheteCrateUrl* =
    "https://static.crates.io/crates/cargo-machete/cargo-machete-" &
    CargoMacheteVersion & ".crate"
  CargoMacheteCrateSha256* =
    "5b8da2cbb0a4e456c929614f45e7ca3f849c27497c347a7e9229bb3dd4a4570f"

package cargoMacheteSource:
  versions:
    "0.10.1":
      sourceRevision = "v" & CargoMacheteVersion
      sourceUrl = CargoMacheteCrateUrl
      sourceRepository = "https://github.com/bnjbvr/cargo-machete.git"

  fetch:
    url: CargoMacheteCrateUrl
    sha256: CargoMacheteCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.98 stabilized the `Path::is_empty`
    # the crate calls (see the header).
    "cargo >=1.98"
    "rustc >=1.98"
    when not defined(windows):
      # No crate compiles C for a gnu or darwin target, but rustc links the
      # executable through `cc` from PATH (decision 35). On the msvc target
      # the linker is MSVC's, from the ambient environment.
      "gcc >=11"

  config:
    discard

  # Backticks because the name carries a hyphen: `executable cargo-machete:`
  # parses as the infix expression `cargo - machete` and registers nothing.
  executable `cargo-machete`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoMacheteSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("cargo-machete")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
