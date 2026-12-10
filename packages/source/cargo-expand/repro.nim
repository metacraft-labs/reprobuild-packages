## `cargo-expand` from source.
##
## cargo-expand prints a crate's source after macro and `#[derive]`
## expansion. The crate, the command and the package this recipe realizes
## (`packages/interfaces/cargo-expand`) are all `cargo-expand`; cargo runs
## it as `cargo expand`.
##
## ## What the version pins
##
## 1.0.130, the latest stable release (published 2026-12-09). Upstream
## publishes no binaries, so this recipe is the only realization of that
## version; the interface's Nix arm realizes whatever the catalog's nixpkgs
## pin carries. The `.crate` digest below is the checksum the crates.io
## index publishes for that release, and the archive downloaded on
## 2026-12-10 hashes to it.
##
## ## The toolchain
##
## The crate declares `rust-version = "1.96"` (as does `grep-cli` 0.1.13 in
## its closure), so that is the floor the recipe states; the catalog's
## newer Rust satisfies it.
##
## ## What the closure needs
##
## 170 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). The closure is
## pure Rust: `bat` is built with `regex-fancy` rather than Oniguruma, and
## the build script only records the `prettyplease` version, so no crate
## compiles C. `gcc` is declared because rustc links the executable through
## `cc` on linux-gnu. The one cargo feature, `prettyplease`, is on by
## default and empty (the formatter is not optional), so the recipe keeps
## upstream's defaults and declares no option for it.
##
## ## At run time
##
## The command runs the `cargo` and `rustc` on `PATH` (it sets
## `RUSTC_BOOTSTRAP=1` for `-Zunpretty=expanded` itself, so a stable
## toolchain serves), and runs `rustfmt` only when cargo's configuration
## asks for it (`[expand] rustfmt = true`). Those are the user's toolchain,
## the one whose crate is being expanded, so the recipe declares no runtime
## dependency on them.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/ca/cargo-expand/package.nix`) builds the default
## features with no inputs, as this recipe does. Spack has no cargo-expand
## package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.97.0 installed `cargo-expand`, and `cargo expand` answered
## `--help` and `--version` from the installed tree.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoExpandVersion* = "1.0.130"
  CargoExpandCrateUrl* =
    "https://static.crates.io/crates/cargo-expand/cargo-expand-" &
    CargoExpandVersion & ".crate"
  CargoExpandCrateSha256* =
    "954647b4bc24eed7bc7fae15a7b4b5d814c189de1bddca709603ad075e373b46"

package cargoExpandSource:
  versions:
    "1.0.130":
      sourceRevision = CargoExpandVersion
      sourceUrl = CargoExpandCrateUrl
      sourceRepository = "https://github.com/dtolnay/cargo-expand.git"

  fetch:
    url: CargoExpandCrateUrl
    sha256: CargoExpandCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.96 is the crate's `rust-version`.
    "cargo >=1.96"
    "rustc >=1.96"
    when not defined(windows):
      # No crate compiles C, but rustc links the executable through `cc`
      # from PATH (decision 35). On the msvc target the linker is MSVC's,
      # from the ambient environment.
      "gcc >=11"

  config:
    discard

  # Backticks because the name carries a hyphen: `executable cargo-expand:`
  # parses as the infix expression `cargo - expand` and registers nothing.
  executable `cargo-expand`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoExpandSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("cargo-expand")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
