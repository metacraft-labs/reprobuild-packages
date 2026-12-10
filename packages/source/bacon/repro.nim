## `bacon` from source: the background Rust code checker.
##
## bacon (https://github.com/Canop/bacon) watches a Cargo project and re-runs
## `cargo check`, `clippy`, the tests or any job of its `bacon.toml` whenever
## a source file changes. This recipe realizes the `bacon` interface in
## `packages/interfaces/bacon`.
##
## ## What the version pins
##
## 3.26.0, upstream's newest release and the version the interface's archive
## arm fetches. The source is the crates.io `.crate`, not the GitHub tag
## archive: both carry the same tree, but the `.crate` is what the lockfile's
## own checksums are computed against. Its SHA-256 is the checksum crates.io
## publishes for it in the registry index (`cksum`), and the bytes downloaded
## on 2026-12-10 match it.
##
## Build status: built in the cloud sandbox (V2): a path-mode build
## (`--tool-provisioning=path`, Rust 1.97.0) on x86_64 Linux, with the
## default features, then `bacon --version` and `bacon --list-jobs` in a
## scratch Cargo project.
##
## ## Features, against Nixpkgs
##
## Upstream's default feature set is empty, and so is this recipe's default
## build, as in Nixpkgs (`pkgs/by-name/ba/bacon`). Upstream's two optional
## features:
##
## * `clipboard` (copying a job's report) is offered as the `config:` value
##   `withClipboard`, off by default. On Linux it adds `arboard` over
##   `x11rb`, all Rust, so it needs no further build dependency.
## * `sound` (a sound when a job ends) is what Nixpkgs exposes as
##   `withSound`, off by default there too. It is not offered here: it links
##   ALSA through `alsa-sys`, which finds it with pkg-config, and a `config:`
##   value cannot add a build dependency, so the option would either fail to
##   build or make every build declare `alsa-lib` and `pkg-config`.
##
## Spack has no bacon package.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `.crate`'s `Cargo.lock` (359, the optional features' crates included, as
## the lockfile lists them), generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/bacon/cargo-vendor.manifest
##
## The default build compiles no C. `gcc` is declared because rustc links the
## executable through `cc` from `PATH`, and an action's `PATH` holds only what
## the recipe declares.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BaconVersion* = "3.26.0"
  BaconCrateUrl* =
    "https://static.crates.io/crates/bacon/bacon-" & BaconVersion & ".crate"
  BaconCrateSha256* =
    "2550a220971b0d2c96e0fd698ba12945bfca3e9bf53fdf26af1f5fa001e6a6e3"
  BaconWithClipboardKey* = "package.baconSource.withClipboard"
    ## The `config:` value that turns upstream's `clipboard` feature on.

proc baconFeatures*(withClipboard: bool): seq[string] =
  ## The cargo features a build enables for the recipe's `config:` values.
  if withClipboard:
    result.add("clipboard")

package baconSource:
  versions:
    "3.26.0":
      sourceRevision = BaconVersion
      sourceUrl = BaconCrateUrl
      sourceRepository = "https://github.com/Canop/bacon.git"

  fetch:
    url: "https://static.crates.io/crates/bacon/bacon-3.26.0.crate"
    sha256: "2550a220971b0d2c96e0fd698ba12945bfca3e9bf53fdf26af1f5fa001e6a6e3"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    ## Upstream's `clipboard` cargo feature: copy a job's report to the
    ## clipboard (X11 on Linux, through pure-Rust crates). Off, as upstream's
    ## default build has it.
    withClipboard: bool = false

  executable bacon:
    discard

  build:
    setCurrentOwningPackageOverride("baconSource")
    try:
      let pkg = cargo_package(features = baconFeatures(
        readConfigurable[bool](BaconWithClipboardKey, false)))
      discard pkg.executable("bacon")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # bacon runs `cargo` (and whatever its jobs name) in the watched project,
    # from the user's PATH; it links nothing beyond libc.
    discard
