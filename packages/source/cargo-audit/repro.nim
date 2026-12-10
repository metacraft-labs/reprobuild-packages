## `cargo-audit` from source.
##
## cargo-audit checks a Rust project's `Cargo.lock`, and compiled Rust
## binaries, against the RustSec advisory database. The crate, the command
## and the package this recipe realizes (`packages/interfaces/cargo-audit`)
## are all `cargo-audit`; cargo runs it as `cargo audit`.
##
## ## What the version pins
##
## 0.23.0, the latest stable release (published 2026-11-10), the version
## whose upstream Linux binary the interface pins: an alternative
## realization of one package, not a second package. The `.crate` digest
## below is the checksum the crates.io index publishes for that release,
## and the archive downloaded on 2026-12-10 hashes to it. The crate carries
## its own `Cargo.lock`, resolved for the published package rather than for
## upstream's workspace (whose path members it pins at the same versions
## from crates.io).
##
## ## The toolchain
##
## The crate declares `rust-version = "1.88"`, and no crate that compiles
## declares more, so that is the floor the recipe states.
##
## ## Options
##
## Two `config:` options select upstream's cargo features, so the build
## passes `--no-default-features` and names each feature it keeps:
##
## * `binaryScanning` (on): upstream's one default feature,
##   `binary-scanning`, which audits compiled binaries (`cargo audit bin`)
##   as well as lockfiles.
## * `fix` (on): the experimental `cargo audit fix` subcommand. Upstream
##   leaves it off; Nixpkgs builds it (`buildFeatures = [ "fix" ]`), and so
##   does this recipe by default. It adds no crate to the build.
##
## ## What the closure needs
##
## 362 crates, every one from crates.io, vendored from the manifest beside
## this file (generated from the crate's own `Cargo.lock`). The advisory
## database is fetched with gix (pure Rust: no libgit2, and its zlib is
## `zlib-rs`) over HTTPS through reqwest with rustls; certificates come from
## the system store through the platform verifier. reqwest 0.13's `rustls`
## feature selects `aws-lc-rs` as the crypto provider, and no feature of
## cargo-audit or rustsec can choose another, so `aws-lc-sys` is the one
## crate that compiles C. Its build script picks the `cc` builder for this
## target, from the C sources and bindings it ships pregenerated: no cmake,
## perl, nasm, Go or bindgen, and `gcc` is the compiler `cc` runs. The
## recipe pins that choice with `AWS_LC_SYS_CMAKE_BUILDER=0`, so a cmake
## found on `PATH` is never picked up silently, and turns off the build
## script's search for an AWS-LC already installed on the build host
## (`AWS_LC_SYS_USE_SYSTEM=0`). `ring` is in the lock but no enabled feature
## reaches it.
##
## ## Prior art, and where this recipe departs from it
##
## Nixpkgs (`pkgs/by-name/ca/cargo-audit/package.nix`) builds with
## `buildFeatures = [ "fix" ]`, as this recipe does by default, and lists
## `pkg-config`, `openssl` and `zlib` as inputs. Neither the 0.22 lock it
## builds nor this one has a crate that would use them (no `openssl-sys`,
## no `libz-sys`), so this recipe declares none of them. Spack has no
## cargo-audit package.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## with rustc 1.97.0 installed `cargo-audit`, and `cargo audit` answered
## `--help` and `--version` from the installed tree. Its help lists the `fix`
## and `bin` subcommands that the `fix` and `binaryScanning` options, both
## on by default, add.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CargoAuditVersion* = "0.23.0"
  CargoAuditCrateUrl* =
    "https://static.crates.io/crates/cargo-audit/cargo-audit-" &
    CargoAuditVersion & ".crate"
  CargoAuditCrateSha256* =
    "956f85aedfb64db887ec38466f982fc2b1ae55de726d4a12f2fddd5b812c6446"

  CargoAuditBinaryScanningConfigKey* =
    "package.cargoAuditSource.binaryScanning"
    ## The key of the `binaryScanning` configurable declared below.
  CargoAuditFixConfigKey* = "package.cargoAuditSource.fix"
    ## The key of the `fix` configurable declared below.

  CargoAuditEnv* = @[
    # The `cc` builder, from the sources aws-lc-sys ships pregenerated;
    # never a cmake that happens to be on PATH.
    ("AWS_LC_SYS_CMAKE_BUILDER", "0"),
    # Build AWS-LC from the vendored crate, never link one the build host
    # has installed.
    ("AWS_LC_SYS_USE_SYSTEM", "0"),
  ]

func cargoAuditFeatures*(binaryScanning, fix: bool): seq[string] =
  ## The cargo features for one setting of the two options, passed with
  ## `--no-default-features`.
  if binaryScanning:
    result.add("binary-scanning")
  if fix:
    result.add("fix")

proc cargoAuditRequestedFeatures*(): seq[string] =
  ## The features this build asks for: the two configurables, each read
  ## through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  cargoAuditFeatures(
    readConfigurable[bool](CargoAuditBinaryScanningConfigKey),
    readConfigurable[bool](CargoAuditFixConfigKey))

package cargoAuditSource:
  versions:
    "0.23.0":
      sourceRevision = "cargo-audit/v" & CargoAuditVersion
      sourceUrl = CargoAuditCrateUrl
      sourceRepository = "https://github.com/rustsec/rustsec.git"

  fetch:
    url: CargoAuditCrateUrl
    sha256: CargoAuditCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain; 1.88 is the crate's `rust-version`.
    "cargo >=1.88"
    "rustc >=1.88"
    when not defined(windows):
      # `aws-lc-sys` compiles AWS-LC's C through the `cc` crate, and rustc
      # links the executable through `cc`. On the msvc target `cc` resolves
      # `cl.exe` from the ambient MSVC environment, so this entry would be
      # an unused install there; on gnu and darwin targets it is the
      # compiler `cc` actually runs.
      "gcc >=11"

  config:
    ## Audit compiled Rust binaries (`cargo audit bin`) as well as
    ## lockfiles: upstream's default feature `binary-scanning`.
    binaryScanning: bool = true
    ## Build the experimental `cargo audit fix` subcommand (upstream's
    ## `fix` feature, which adds no crate). On, as Nixpkgs builds it.
    fix: bool = true

  # Backticks because the name carries a hyphen: `executable cargo-audit:`
  # parses as the infix expression `cargo - audit` and registers nothing.
  executable `cargo-audit`:
    discard

  build:
    setCurrentOwningPackageOverride("cargoAuditSource")
    try:
      let pkg = cargo_package(features = cargoAuditRequestedFeatures(),
        noDefaultFeatures = true, extraEnv = CargoAuditEnv)
      discard pkg.executable("cargo-audit")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
