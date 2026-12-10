## `broot` from source: the tree navigator, with `br` for changing directory.
##
## ## What the version pins, and where the digests come from
##
## broot 1.62.0, the newest release on crates.io. The source is the crates.io
## `.crate`; its SHA-256 is the checksum crates.io publishes for it in the
## sparse index (`https://index.crates.io/br/oo/broot`), and the bytes
## downloaded on 2026-12-10 matched it. `cargo-vendor.manifest` beside this
## file was generated with `tools/cargo_vendor_manifest.nim` from the
## `Cargo.lock` inside that `.crate`; its checksums are the registry's, as
## the lock records them.
##
## Status: built in the cloud sandbox (V2): `repro build --tool-provisioning=path`
## with rustc 1.97.0, then `broot --version` answered `broot 1.62.0`.
##
## ## Features, and the prior art they mirror
##
## `clipboard`, the feature nixpkgs (`pkgs/by-name/br/broot`) builds; the
## other upstream features (`sixel`, `kitty-csi-check`) stay off, as there.
## `-d:brootFeatures=<comma list>` replaces the list. Spack has no `broot`
## package.
##
## Nixpkgs still declares `libgit2`, `pkg-config` and
## `RUSTONIG_SYSTEM_LIBONIG` for broot; since 1.60 broot reads git through
## `gix` (pure Rust) and has no Oniguruma, so none of them is used and none is
## declared here. The clipboard on Linux goes through `x11rb`, which speaks
## the X11 protocol in Rust and links no libxcb. The closure compiles no C
## for this target: the build needs rustc, cargo and the `cc` driver rustc
## links through.
##
## ## The shell function
##
## `br`, the function that lets broot change the shell's directory, is
## printed by `broot --print-shell-function <shell>`; nixpkgs generates it at
## install time and sets `BR_INSTALL=no` in a wrapper so broot does not offer
## to edit the user's rc files. A Reprobuild profile sources the printed
## function itself, so this recipe installs the executable only.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BrootVersion* = "1.62.0"
  BrootCrateUrl* =
    "https://static.crates.io/crates/broot/broot-" & BrootVersion & ".crate"
  BrootCrateSha256* =
    "48de10bb88c65ff7292e3a8c76aa5e3cf8f7125cbf0481809213b5863152171d"
  BrootFeatureList {.strdefine: "brootFeatures".} = "clipboard"
  BrootFeatures* =
    if BrootFeatureList.len == 0: newSeq[string]()
    else: BrootFeatureList.split(',')

package brootSource:
  versions:
    "1.62.0":
      sourceRevision = "v" & BrootVersion
      sourceUrl = BrootCrateUrl
      sourceRepository = "https://github.com/Canop/broot.git"

  fetch:
    url: "https://static.crates.io/crates/broot/broot-1.62.0.crate"
    sha256: "48de10bb88c65ff7292e3a8c76aa5e3cf8f7125cbf0481809213b5863152171d"
    extractStrip: 1

  nativeBuildDeps:
    # `rust-version = "1.85"` in Cargo.toml.
    "cargo >=1.85"
    "rustc >=1.85"
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable broot:
    discard

  build:
    setCurrentOwningPackageOverride("brootSource")
    try:
      let pkg = cargo_package(features = BrootFeatures)
      discard pkg.executable("broot")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
