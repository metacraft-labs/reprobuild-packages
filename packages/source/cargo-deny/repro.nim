## `cargo-deny` from source.
##
## cargo-deny checks a Rust project's dependency graph against its policy:
## licences, security advisories, banned or duplicate crates and allowed
## sources. The crate, the command and the package this recipe realizes
## (`packages/interfaces/cargo-deny`) are all `cargo-deny`; cargo runs it as
## `cargo deny`.
##
## ## What the version pins
##
## 0.22.3, the latest stable release (published 2026-12-03), the version
## whose upstream Linux binary the interface pins: an alternative
## realization of one package, not a second package. The `.crate` digest
## below is the checksum the crates.io index publishes for that release,
## and the archive downloaded on 2026-12-10 hashes to it.
##
## ## The toolchain
##
## The crate declares `rust-version = "1.95.0"`, and so do crates in its
## lock (spdx 0.13.7, parking_lot 0.13.0, parking_lot_core 0.10.0 and
## lock_api 0.5.0), so the recipe asks for `cargo` and `rustc` 1.95 or
## newer. The catalog realizes that range with its 1.97.1 release; its
## 1.94 default cannot build this version.
##
## ## What the closure needs
##
## 187 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). Two of them
## compile C through the `cc` crate: `ring`, which ships its assembly
## pregenerated (no perl, no nasm), and `zstd-sys`, which builds the
## zstd 1.6.0 sources it bundles (spdx keeps its licence-text cache
## zstd-compressed). Both are unconditional dependencies, so no feature can
## remove them, and `gcc` is the compiler `cc` runs. Nothing needs cmake,
## perl or pkg-config, and nothing links a system library.
##
## The crate has no cargo features of its own. Since 0.19.1 it links no git
## library (it used gix before) and no TLS stack (the `ureq` and `rustls`
## in its lock serve its tests only, and the build never compiles them): it
## runs the `git` command to fetch its advisory databases and
## `cargo metadata` to read the graph, so `cargo deny check advisories`
## needs `git` on `PATH` at run time unless it is given `--offline` or
## `--disable-fetch`. Nixpkgs does not add `git` to the runtime closure
## either, and neither does this recipe.
##
## ## Prior art, and where this recipe departs from it
##
## Nixpkgs (`pkgs/by-name/ca/cargo-deny/package.nix`) builds the same
## closure with no feature flags, but links the system zstd through
## pkg-config (`ZSTD_SYS_USE_PKG_CONFIG`). This recipe keeps the bundled
## zstd, as upstream's own release build does, so the executable links no
## library beyond libc and the build needs no zstd or pkg-config package.
## Spack has no cargo-deny package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.97.0 installed `cargo-deny`, and `cargo deny` answered
## `--help` and `--version` from the installed tree.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoDenyVersion* = "0.22.3"
  CargoDenyCrateUrl* =
    "https://static.crates.io/crates/cargo-deny/cargo-deny-" &
    CargoDenyVersion & ".crate"
  CargoDenyCrateSha256* =
    "39c10a2c29076ff15e0d74433ec96de99e81b24b8d96d1d45dd9cea2b6cfd506"

package cargoDenySource:
  versions:
    "0.22.3":
      sourceRevision = CargoDenyVersion
      sourceUrl = CargoDenyCrateUrl
      sourceRepository = "https://github.com/EmbarkStudios/cargo-deny.git"

  fetch:
    url: CargoDenyCrateUrl
    sha256: CargoDenyCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.95 is the crate's `rust-version`.
    "cargo >=1.95"
    "rustc >=1.95"
    when not defined(windows):
      # `ring` and `zstd-sys` compile C through the `cc` crate, and rustc
      # links the executable through `cc`. On the msvc target `cc` resolves
      # `cl.exe` from the ambient MSVC environment, so this entry would be
      # an unused install there; on gnu and darwin targets it is the
      # compiler `cc` actually runs.
      "gcc >=11"

  config:
    discard

  # Backticks because the name carries a hyphen: `executable cargo-deny:`
  # parses as the infix expression `cargo - deny` and registers nothing.
  executable `cargo-deny`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoDenySource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("cargo-deny")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
