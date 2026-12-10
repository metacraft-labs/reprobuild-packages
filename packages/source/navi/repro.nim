## `navi` from source: the interactive command-line cheat-sheet runner.
##
## ## What the version pins, and where the digests come from
##
## navi 2.24.0, the newest release on crates.io. The source is the crates.io
## `.crate`; its SHA-256 is the checksum crates.io publishes for it in the
## sparse index (`https://index.crates.io/na/vi/navi`), and the bytes
## downloaded on 2026-12-10 matched it. `cargo-vendor.manifest` beside this
## file was generated with `tools/cargo_vendor_manifest.nim` from the
## `Cargo.lock` inside that `.crate`; its checksums are the registry's, as
## the lock records them.
##
## Status: built in the cloud sandbox (V2): `repro build --tool-provisioning=path`
## with rustc 1.97.0, then `navi --version` answered `navi 2.24.0`.
##
## ## Features, and the prior art they mirror
##
## No features, upstream's default and the one nixpkgs
## (`pkgs/by-name/na/navi`) and Spack (`navi`, a plain `cargo install` with
## no variants) build. Upstream's two features only remove capabilities
## (`disable-command-execution`, `disable-repo-management`); a deployment
## that wants either passes `-d:naviFeatures=<comma list>`.
##
## The closure compiles no C: the build needs rustc, cargo and the `cc`
## driver rustc links through.
##
## ## At run time
##
## navi's interactive finder is `fzf`; nixpkgs wraps the executable with
## `fzf` on `PATH` (its `withFzf ? true` option). Here `-d:naviWithFzf=true`
## names `fzf` as a runtime dependency instead of a wrapper. It is off by
## default, unlike nixpkgs: the catalog's `fzf` identity has no realization
## yet, and a declared dependency is resolved when the recipe is built, so
## naming it would make navi unbuildable on a host without `fzf` on `PATH`.
## A profile installs `fzf` (or `skim`) beside navi; `navi --print` and the
## shell widgets' print mode need neither. `navi repo` also runs `git`, and
## the cheat.sh and tldr sources run `wget`/`curl`; those stay optional, as
## in nixpkgs.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NaviVersion* = "2.24.0"
  NaviCrateUrl* =
    "https://static.crates.io/crates/navi/navi-" & NaviVersion & ".crate"
  NaviCrateSha256* =
    "f34c1bb044007957e74ab225c01efa9de45a73329968626efa0c48b5395a1da9"
  NaviFeatureList {.strdefine: "naviFeatures".} = ""
  NaviFeatures* =
    if NaviFeatureList.len == 0: newSeq[string]()
    else: NaviFeatureList.split(',')
  NaviWithFzf* {.booldefine: "naviWithFzf".} = false

package naviSource:
  versions:
    "2.24.0":
      sourceRevision = "v" & NaviVersion
      sourceUrl = NaviCrateUrl
      sourceRepository = "https://github.com/denisidoro/navi.git"

  fetch:
    url: "https://static.crates.io/crates/navi/navi-2.24.0.crate"
    sha256: "f34c1bb044007957e74ab225c01efa9de45a73329968626efa0c48b5395a1da9"
    extractStrip: 1

  nativeBuildDeps:
    # The crate's `rust-toolchain.toml` names 1.81.0; only rustup reads it.
    "cargo >=1.81"
    "rustc >=1.81"
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable navi:
    discard

  build:
    setCurrentOwningPackageOverride("naviSource")
    try:
      let pkg = cargo_package(features = NaviFeatures)
      discard pkg.executable("navi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    when NaviWithFzf:
      "fzf"
    else:
      discard
