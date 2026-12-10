## `toml-cli` from source.
##
## gnprice's toml-cli: a command that gets and sets keys in TOML files
## (`toml get Cargo.toml package.name`, `toml set config.toml a.b 1`), the
## TOML counterpart of what jq does for JSON. The crate is `toml-cli` and the
## command it installs is `toml` (its one `[[bin]]`); the package this recipe
## realizes is `toml-cli`, the name crates.io, nixpkgs and the catalog's
## interface use. Not to be confused with the unrelated Python project of
## the same name.
##
## ## What the closure needs
##
## 59 crates, all from crates.io, pinned by the `Cargo.lock` the published
## crate carries and committed as the manifest beside this file. The closure
## is pure Rust: `cc` is in it only as a build dependency of `backtrace`,
## whose build script compiles C on Android targets alone. rustc still links
## the executable through `cc` from PATH on gnu and darwin targets, which is
## why `gcc` is declared there; on the msvc target the linker comes from the
## MSVC environment the dev environment activates.
##
## The manifest was generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted crate>/Cargo.lock \
##       packages/source/toml-cli/cargo-vendor.manifest
##
## and every entry carries the SHA-256 crates.io publishes for that crate
## version (the lock's `checksum`).
##
## ## Digest and build status
##
## The crate's SHA-256 is the `cksum` crates.io publishes for toml-cli 0.2.3
## in its index; the crate downloaded on 2026-12-10 hashed to the same value.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with cargo and rustc 1.97.0 on 2026-12-10, whose `toml --version` reports
## `toml-cli 0.2.3`.
##
## ## Options
##
## Upstream declares no cargo features, so there is nothing to mirror from
## nixpkgs (which builds the crate with defaults) or Spack (which has no
## package for it).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TomlCliVersion* = "0.2.3"
  TomlCliCrateUrl* =
    "https://static.crates.io/crates/toml-cli/toml-cli-" & TomlCliVersion &
    ".crate"
  TomlCliCrateSha256* =
    "9435b954dc227fa797e27b9f37656f03646357025d4514976df1ad81791329e8"

package tomlCliSource:
  versions:
    "0.2.3":
      sourceRevision = "v" & TomlCliVersion
      sourceUrl = TomlCliCrateUrl
      sourceRepository = "https://github.com/gnprice/toml-cli.git"

  fetch:
    url: TomlCliCrateUrl
    sha256: TomlCliCrateSha256
    # A `.crate` wraps its tree in one `toml-cli-0.2.3/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # rustc links a native executable through `cc` from PATH (upstream's
      # default linker on linux-gnu and darwin), and an action's PATH holds
      # only what the recipe declares. On the msvc target the linker is
      # MSVC's, so this entry would be an unused install there.
      "gcc >=11"

  config:
    discard

  executable toml:
    discard

  build:
    setCurrentOwningPackageOverride("tomlCliSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("toml")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
