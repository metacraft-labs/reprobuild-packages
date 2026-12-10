## `viu` from source: a terminal image viewer.
##
## viu draws an image in the terminal with the kitty or iTerm graphics
## protocol where the terminal offers one, and with Unicode half blocks
## everywhere else. The package this recipe realizes is `viu`,
## `packages/interfaces/viu`; crates.io publishes the crate under the same
## name.
##
## ## What the version pins
##
## 1.6.1, the newest release (upstream tag `v1.6.1`), the same version the
## interface's release archive carries.
##
## Digest: `ViuCrateSha256` is the `cksum` the crates.io index publishes for
## `viu` 1.6.1, and equals the SHA-256 of the crate downloaded on
## 2026-12-10. Every entry of `cargo-vendor.manifest` was compared with the
## index's `cksum` for that crate version the same day.
##
## Built in the cloud sandbox (V2): `repro build packages/source/viu
## --tool-provisioning=path --daemon=off` on Linux x86_64, with rustc and
## cargo 1.97.0 and gcc 15.2 from PATH, and the installed `viu --version`
## printed `viu 1.6.1`.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` pins all 162 crates of the `Cargo.lock` the crate
## ships, generated with
## `nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock`. The highest
## `rust-version` among them is 1.85 (`image` 0.25.9, `moxcms`), which sets
## the toolchain floor below.
##
## The default closure is pure Rust. `sixel-sys` is in the lock file but is
## compiled only for upstream's `sixel` feature, which links libsixel; the
## catalog carries no libsixel, so that feature is not offered (see options).
##
## ## Options, after nixpkgs
##
## nixpkgs (`pkgs/by-name/vi/viu/package.nix`) has one switch,
## `withSixel ? false`, which enables upstream's `sixel` feature and adds
## libsixel. `ViuOptions.withSixel` keeps the name and the default, and
## selects upstream's `icy_sixel` feature instead: the same sixel output from
## a pure-Rust encoder, with no C library to build or link. Spack has no viu
## package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ViuVersion* = "1.6.1"
  ViuCrateUrl* =
    "https://static.crates.io/crates/viu/viu-" & ViuVersion & ".crate"
  ViuCrateSha256* =
    "3b8a8c6078f4f850a46ffe7b29605567c9155fa1a2b314af85a8c65a39e6898e"

type
  ViuOptions* = object
    ## The build's feature switches, named after nixpkgs' arguments.
    withSixel*: bool
      ## Sixel output for terminals without a richer graphics protocol,
      ## through upstream's pure-Rust `icy_sixel` feature.

const ViuDefaults* = ViuOptions(withSixel: false)
  ## nixpkgs' defaults: no sixel encoder.

proc viuFeatures*(options: ViuOptions): seq[string] =
  ## The Cargo features `options` selects, on top of the crate's defaults
  ## (upstream's `default` feature list is empty).
  if options.withSixel:
    result.add("icy_sixel")

package viuSource:
  versions:
    "1.6.1":
      sourceRevision = "v" & ViuVersion
      sourceUrl = ViuCrateUrl
      sourceRepository = "https://github.com/atanunq/viu.git"

  fetch:
    url: ViuCrateUrl
    sha256: ViuCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.85"
    "rustc >=1.85"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what the
    # recipe declares (decision 35). No crate of the default closure
    # compiles C.
    "gcc >=11"

  config:
    discard

  executable viu:
    discard

  build:
    setCurrentOwningPackageOverride("viuSource")
    try:
      let pkg = cargo_package(features = viuFeatures(ViuDefaults))
      discard pkg.executable("viu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
