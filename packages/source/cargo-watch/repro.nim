## `cargo-watch` from source.
##
## cargo-watch watches a Cargo project's sources and runs cargo commands
## when they change. The crate, the command and the package this recipe
## realizes (`packages/interfaces/cargo-watch`) are all `cargo-watch`; cargo
## runs it as `cargo watch`.
##
## ## What the version pins
##
## 8.5.3, the latest and, by upstream's own account, the last release
## (published 2024-10-02; the project is on life support and recommends
## `bacon` or `watchexec`), the version whose upstream Linux binary the
## interface pins: an alternative realization of one package, not a second
## package. The `.crate` digest below is the checksum the crates.io index
## publishes for that release, and the archive downloaded on 2026-12-10
## hashes to it.
##
## ## The toolchain
##
## The crate declares `rust-version = "1.75.0"`, and no crate that compiles
## declares more, so that is the floor the recipe states. Its lock pins
## `time` 0.3.36, which current compilers still accept.
##
## ## What the closure needs
##
## 253 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). For a Linux
## target the closure is pure Rust: inotify through `inotify-sys`'s
## declarations, the desktop notification through `notify-rust`'s pure-Rust
## D-Bus client (`zbus`), and no crate compiles C. `cc` is in the lock as a
## build dependency of crates that only other platforms compile (`nix` on
## DragonFly, the macOS notification and Haiku time-zone crates). `gcc` is
## declared because rustc links the executable through `cc` on linux-gnu.
## The crate has no cargo features; its release profile (fat LTO, one
## codegen unit, `panic = "abort"`) applies as upstream wrote it.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/ca/cargo-watch/package.nix`) builds 8.5.3 with no
## inputs, features or environment on Linux, as this recipe does. Spack has
## no cargo-watch package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.97.0 installed `cargo-watch`, and `cargo watch` answered
## `--help` and `--version` from the installed tree.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoWatchVersion* = "8.5.3"
  CargoWatchCrateUrl* =
    "https://static.crates.io/crates/cargo-watch/cargo-watch-" &
    CargoWatchVersion & ".crate"
  CargoWatchCrateSha256* =
    "6fee2a949f4d075f1d2ff3bc49feba865145eae3367f331596ecb47477903a16"

package cargoWatchSource:
  versions:
    "8.5.3":
      sourceRevision = "v" & CargoWatchVersion
      sourceUrl = CargoWatchCrateUrl
      sourceRepository = "https://github.com/watchexec/cargo-watch.git"

  fetch:
    url: CargoWatchCrateUrl
    sha256: CargoWatchCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.75 is the crate's `rust-version`.
    "cargo >=1.75"
    "rustc >=1.75"
    when not defined(windows):
      # No crate compiles C for a Linux target, but rustc links the
      # executable through `cc` from PATH (decision 35). On the msvc target
      # the linker is MSVC's, from the ambient environment.
      "gcc >=11"

  config:
    discard

  # Backticks because the name carries a hyphen: `executable cargo-watch:`
  # parses as the infix expression `cargo - watch` and registers nothing.
  executable `cargo-watch`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoWatchSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("cargo-watch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
