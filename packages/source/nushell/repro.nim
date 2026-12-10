## Nushell from source: a shell whose pipelines carry structured data
## (tables, records, lists) instead of text. Its command is `nu`.
##
## Realizes the `nushell` interface (`packages/interfaces/nushell`), at the
## same version its release archives pin.
##
## ## Source and digest
##
## 0.117.0, the latest release, from the `nu` crate on crates.io: the
## published crate carries the binary's `Cargo.lock` (783 packages), and
## crates.io serves it where GitHub's tag archive is not reachable from
## every build host. The SHA-256 is the checksum the crates.io index
## publishes for `nu` 0.117.0, and matches the crate downloaded on
## 2026-12-10. The workspace's other `nu-*` crates arrive through the
## vendor manifest like any other dependency; regenerate it with:
##
##     nim c --out:/tmp/cargo_vendor_manifest \
##       --nimcache:/tmp/nimcache-cargo_vendor_manifest \
##       tools/cargo_vendor_manifest.nim
##     /tmp/cargo_vendor_manifest <extracted nu crate>/Cargo.lock \
##       packages/source/nushell/cargo-vendor.manifest
##
## ## Prior art and options
##
## Nixpkgs (`pkgs/by-name/nu/nushell/package.nix`) builds the crate's
## default features and exposes two override arguments; this recipe mirrors
## both as `config:` options with the same defaults:
##
## * `defaultFeatures` (default on; Nixpkgs `withDefaultFeatures`): the
##   crate's `default` set -- `dap`, `lsp`, `mcp`, `network`, `plugin`,
##   `rustls-tls`, `sqlite` and `trash-support`. Off passes
##   `--no-default-features`.
## * `additionalFeatures` (default empty; Nixpkgs `additionalFeatures`): a
##   comma-separated list of further crate features, such as
##   `system-clipboard` (the one feature `full` adds to `default`). Only
##   features whose native code this recipe declares are accepted:
##   `native-tls` and `static-link-openssl` would link OpenSSL, which the
##   default `rustls-tls` build does not need, and are refused.
##
## Spack has no nushell package.
##
## ## What the closure compiles besides Rust
##
## C through the `cc` crate: `ring` (rustls' crypto), SQLite (`rusqlite`'s
## `bundled` feature), libgit2 and zlib (`libgit2-sys` and `libz-sys`, which
## build their bundled sources when no system copy is found through
## pkg-config, and none is declared), and LMDB (`lmdb-master-sys`). So the
## recipe declares a C compiler beside `cargo` and `rustc`, and no
## libraries. Nixpkgs links system zstd, libgit2 and SQLite instead; this
## recipe keeps the bundled copies the crate pins, so the result does not
## depend on which versions the catalog carries.
##
## The crate asks for Rust 1.97.1 (`rust-version`, and its
## `rust-toolchain.toml`).
##
## Built in the cloud sandbox (V2): `repro build packages/source/nushell
## --tool-provisioning=path` on Linux x86_64 with Rust 1.99.1 and GCC 15.2,
## in 15 minutes on 4 vCPU. `nu --version` reports 0.117.0, `version`
## lists exactly the default features, and the binary links only libc,
## libm and libgcc_s.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NushellVersion* = "0.117.0"
  NushellCrateUrl* =
    "https://static.crates.io/crates/nu/nu-" & NushellVersion & ".crate"
  NushellCrateSha256* =
    "136fc734fe97c961c84d1d5b77c629b36a15ca24204b2d62dcd7920ed0d56e29"
  NushellDefaultFeaturesConfigKey* = "package.nushellSource.defaultFeatures"
    ## The key of the `defaultFeatures` configurable.
  NushellAdditionalFeaturesConfigKey* =
    "package.nushellSource.additionalFeatures"
    ## The key of the `additionalFeatures` configurable.
  NushellSelectableFeatures* = [
    "dap", "lsp", "mcp", "network", "plugin", "rustls-tls", "sqlite",
    "trash-support", "system-clipboard", "full", "stable",
  ]
    ## The crate features `additionalFeatures` may name: every feature of
    ## `nu` 0.117.0 except the two that link OpenSSL.

func nushellFeatures*(additionalFeatures = ""): seq[string] =
  ## The `--features` list for one value of `additionalFeatures`: its
  ## comma-separated entries, trimmed, in order, without repeats. Refuses a
  ## name the crate does not define or that would link OpenSSL.
  for raw in additionalFeatures.split(','):
    let feature = raw.strip()
    if feature.len == 0:
      continue
    if feature notin NushellSelectableFeatures:
      raise newException(ValueError,
        "nushell: `" & feature & "` is not a feature this recipe can " &
        "build; choose from " & NushellSelectableFeatures.join(", "))
    if feature notin result:
      result.add(feature)

proc nushellDefaultFeaturesRequested*(): bool =
  ## The `defaultFeatures` configurable, `true` unless overridden.
  readConfigurable[bool](NushellDefaultFeaturesConfigKey)

proc nushellFeaturesRequested*(): seq[string] =
  ## The `additionalFeatures` configurable, parsed.
  nushellFeatures(readConfigurable[string](NushellAdditionalFeaturesConfigKey))

package nushellSource:
  versions:
    "0.117.0":
      sourceRevision = NushellVersion
      sourceUrl = NushellCrateUrl
      sourceRepository = "https://github.com/nushell/nushell.git"

  fetch:
    url: NushellCrateUrl
    sha256: NushellCrateSha256
    # A `.crate` wraps its tree in one `nu-<version>/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.97"
    "rustc >=1.97"
    # The `cc` crate's compiler for ring, SQLite, libgit2, zlib and LMDB,
    # and the driver rustc links through.
    "gcc >=11"

  config:
    ## Build the crate's `default` feature set (Nixpkgs:
    ## `withDefaultFeatures`).
    defaultFeatures: bool = true
    ## Further crate features, comma-separated (Nixpkgs:
    ## `additionalFeatures`), e.g. `system-clipboard`.
    additionalFeatures: string = ""

  executable nu:
    discard

  build:
    setCurrentOwningPackageOverride("nushellSource")
    try:
      let pkg = cargo_package(
        features = nushellFeaturesRequested(),
        noDefaultFeatures = not nushellDefaultFeaturesRequested())
      discard pkg.executable("nu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
