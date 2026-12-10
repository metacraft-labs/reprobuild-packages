## `mcfly` from source: shell history search with a local neural-network
## ranking, the local-only alternative to `atuin`.
##
## ## What the version pins, and where the digests come from
##
## mcfly 0.9.4, the newest release on crates.io. The source is the crates.io
## `.crate`; its SHA-256 is the checksum crates.io publishes for it in the
## sparse index (`https://index.crates.io/mc/fl/mcfly`), and the bytes
## downloaded on 2026-12-10 matched it. Every crate of the closure is pinned
## the same way: `cargo-vendor.manifest` beside this file was generated with
## `tools/cargo_vendor_manifest.nim` from the `Cargo.lock` inside that
## `.crate`, and each checksum there is the one the lock records from the
## registry.
##
## Status: built in the cloud sandbox (V2): `repro build --tool-provisioning=path`
## with rustc 1.97.0, then `mcfly --version` answered `mcfly 0.9.4`.
##
## ## Features, and the prior art they mirror
##
## Upstream's default feature set, which is `sqlite-bundled`
## (`rusqlite/bundled`): the SQLite amalgamation is compiled into the
## executable by the `cc` crate, so the build needs a C compiler and no
## system SQLite or pkg-config. Nixpkgs (`pkgs/by-name/mc/mcfly`) builds the
## same default features; its `pkg-config` and `sqlite` inputs are unused
## while `bundled` is on, so they are not declared here. Nixpkgs also
## rewrites `$(command which mcfly)` in the zsh script to its store path;
## the script already honours `MCFLY_PATH`, so this recipe leaves it alone.
## Spack has no `mcfly` package.
##
## `-d:mcflyFeatures=<comma list>` replaces the feature list (empty: no
## features), the way an override of nixpkgs' `buildFeatures` would; with
## `sqlite-bundled` removed the build links the host's `libsqlite3` instead.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  McflyVersion* = "0.9.4"
  McflyCrateUrl* =
    "https://static.crates.io/crates/mcfly/mcfly-" & McflyVersion & ".crate"
  McflyCrateSha256* =
    "e616125d8210badeebcd7c9319ad014242e75cb144513868a6f735150addeced"
  McflyFeatureList {.strdefine: "mcflyFeatures".} = "sqlite-bundled"
  McflyFeatures* =
    if McflyFeatureList.len == 0: newSeq[string]()
    else: McflyFeatureList.split(',')

package mcflySource:
  versions:
    "0.9.4":
      sourceRevision = "v" & McflyVersion
      sourceUrl = McflyCrateUrl
      sourceRepository = "https://github.com/cantino/mcfly.git"

  fetch:
    url: "https://static.crates.io/crates/mcfly/mcfly-0.9.4.crate"
    sha256: "e616125d8210badeebcd7c9319ad014242e75cb144513868a6f735150addeced"
    extractStrip: 1

  nativeBuildDeps:
    # Edition 2024, so rustc 1.85 or newer.
    "cargo >=1.85"
    "rustc >=1.85"
    # `libsqlite3-sys` (bundled) compiles sqlite3.c through the `cc` crate,
    # and rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable mcfly:
    discard

  build:
    setCurrentOwningPackageOverride("mcflySource")
    try:
      let pkg = cargo_package(
        features = McflyFeatures,
        noDefaultFeatures = true)
      discard pkg.executable("mcfly")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
