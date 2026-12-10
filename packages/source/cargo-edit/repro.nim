## `cargo-edit` from source: `cargo upgrade` and `cargo set-version`.
##
## The crate is `cargo-edit`; it is the package this recipe realizes
## (`packages/interfaces/cargo-edit`), and it installs one command per
## cargo subcommand.
##
## ## What the version pins
##
## 0.13.14, the latest stable release (published 2026-10-21). The `.crate`
## digest below is the checksum the crates.io index publishes for that
## release, and the archive downloaded on 2026-12-10 hashes to it. Upstream
## publishes no binaries, so the interface's only other realization is
## nixpkgs' build.
##
## ## The toolchain
##
## The crate declares `rust-version = "1.97"`, so the recipe asks for
## `cargo` and `rustc` 1.97 or newer, which the catalog realizes with its
## 1.97.1 release. (0.13.13 is the last release that declares 1.92; the
## pin follows the latest release instead.)
##
## ## Features: the two commands that work
##
## Upstream's default features build four executables, `cargo-add`,
## `cargo-rm`, `cargo-upgrade` and `cargo-set-version`. Since cargo-edit
## 0.10 and 0.12 the first two are stubs that always exit with an error
## saying the command has moved into cargo itself (cargo 1.62 and 1.66).
## The recipe builds with the `upgrade` and `set-version` features only
## (`--no-default-features`), so it installs the two commands that do
## something. Both features turn on the same `cli` feature the defaults
## do, so the closure that compiles is the same.
##
## ## What the closure needs
##
## 275 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). `cargo upgrade`
## reads the crates.io index over HTTPS through `ureq` with rustls, whose
## crypto is `ring`; the certificates come from the platform verifier (the
## system store) with the bundled webpki roots. `ring` is the one crate
## that compiles C, through the `cc` crate, from the assembly it ships
## pregenerated (no perl, no nasm), and `gcc` is the compiler `cc` runs.
## There is no OpenSSL and no git library in the build.
##
## The lock also carries `openssl-sys`, `libgit2-sys`, `libssh2-sys` and
## `libz-sys`, but only through a dev-dependency (`cargo-test-support`), so
## `cargo build` never compiles them; they are vendored because `--locked`
## resolves the whole lock.
##
## ## Prior art, and where this recipe departs from it
##
## Nixpkgs (`pkgs/by-name/ca/cargo-edit/package.nix`) builds the default
## features, so it also installs the two stubs, and lists `pkg-config`,
## `openssl` and `zlib` as inputs, which only that test closure uses (its
## check phase is off). This recipe declares neither, and installs only the
## working commands. Spack has no cargo-edit package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.97.0 installed `cargo-upgrade` and `cargo-set-version`, and
## `cargo upgrade` and `cargo set-version` answered `--help` and `--version`
## from the installed tree. Only those two commands were installed: the recipe
## leaves out the `cargo-add` and `cargo-rm` stubs.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoEditVersion* = "0.13.14"
  CargoEditCrateUrl* =
    "https://static.crates.io/crates/cargo-edit/cargo-edit-" &
    CargoEditVersion & ".crate"
  CargoEditCrateSha256* =
    "cbc3680618a069a7aed446cd3082d6fc4a12cdab92b4f9cf47c533d6d2473c44"
  CargoEditFeatures* = @["upgrade", "set-version"]
    ## Built with `--no-default-features`: the defaults also build the
    ## always-failing `cargo-add` and `cargo-rm` stubs.

package cargoEditSource:
  versions:
    "0.13.14":
      sourceRevision = "v" & CargoEditVersion
      sourceUrl = CargoEditCrateUrl
      sourceRepository = "https://github.com/killercup/cargo-edit.git"

  fetch:
    url: CargoEditCrateUrl
    sha256: CargoEditCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.97 is the crate's `rust-version`.
    "cargo >=1.97"
    "rustc >=1.97"
    when not defined(windows):
      # `ring` compiles C through the `cc` crate, and rustc links the
      # executables through `cc`. On the msvc target `cc` resolves `cl.exe`
      # from the ambient MSVC environment, so this entry would be an unused
      # install there; on gnu and darwin targets it is the compiler `cc`
      # actually runs.
      "gcc >=11"

  config:
    discard

  # Backticks because the names carry hyphens: `executable cargo-upgrade:`
  # parses as an infix expression and registers nothing.
  executable `cargo-upgrade`:
    discard

  executable `cargo-set-version`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoEditSource")
    try:
      let pkg = cargo_package(features = CargoEditFeatures,
        noDefaultFeatures = true)
      discard pkg.executable("cargo-upgrade")
      discard pkg.executable("cargo-set-version")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
