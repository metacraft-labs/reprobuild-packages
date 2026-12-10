## `mdbook` from source.
##
## The package this realizes is `mdbook`, whose interface lives in
## reprobuild's standard library (`repro_dsl_stdlib/packages/mdbook.nim`:
## the Nix realization and upstream's release archives). The crate,
## the command and the package all share the name.
##
## ## What the version pins, and where the digest comes from
##
## 0.5.4, the latest stable release. The crate's SHA-256 is crates.io's own
## published checksum for `mdbook` 0.5.4 (the `cksum` of its index entry),
## and matched the downloaded `.crate`. The crate carries upstream's
## `Cargo.lock`; `cargo-vendor.manifest` beside this file pins every crate
## of it (256), generated with `nim r tools/cargo_vendor_manifest.nim`.
## `rust-version` is 1.88. The standard library's release-archive slices
## still pin 0.5.3; moving them is a change to that module, not to this
## recipe.
##
## ## Features, as configuration values
##
## Upstream's default features are `search` (the client-side search index
## in generated books), `serve` (`mdbook serve`'s preview server) and
## `watch` (rebuilding on change). Nixpkgs builds with the defaults; Spack
## has no mdbook package. The three are the `search`, `serve` and `watch`
## configuration values below, on by default, and the build passes
## `--no-default-features` with the features they select.
##
## ## What the closure needs
##
## Nothing but Rust: no crate in the closure runs a C build. `gcc` is
## declared because rustc links the executable through `cc`.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10:
## `repro build packages/source/mdbook --tool-provisioning=path` with
## reprobuild 0.2.38 and rustc/cargo 1.97 from the host, 256 crates vendored
## and compiled offline in 293 s; the executable reports `mdbook v0.5.4`
## and renders a one-chapter book.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MdbookVersion* = "0.5.4"
  MdbookCrateUrl* =
    "https://static.crates.io/crates/mdbook/mdbook-" & MdbookVersion &
    ".crate"
  MdbookCrateSha256* =
    "5f68ffebcd0b9a4eb72aaacc4342bc94e1d63c01893b7c921437f6ef02443699"
  SearchConfigKey* = "package.mdbookSource.search"
  ServeConfigKey* = "package.mdbookSource.serve"
  WatchConfigKey* = "package.mdbookSource.watch"

func mdbookFeatures*(search, serve, watch: bool): seq[string] =
  ## The cargo features the configuration values select. The build passes
  ## `--no-default-features`, so this list is the whole feature set.
  if search:
    result.add("search")
  if serve:
    result.add("serve")
  if watch:
    result.add("watch")

package mdbookSource:
  versions:
    "0.5.4":
      sourceRevision = "v" & MdbookVersion
      sourceUrl = MdbookCrateUrl
      sourceRepository = "https://github.com/rust-lang/mdBook.git"

  fetch:
    url: MdbookCrateUrl
    sha256: MdbookCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.88"
    "rustc >=1.88"
    # The linker rustc drives; no crate here compiles C.
    "gcc >=11"

  config:
    ## The search index in generated books (upstream's `search` feature,
    ## on by default).
    search: bool = true
    ## `mdbook serve` (upstream's `serve` feature, on by default).
    serve: bool = true
    ## `mdbook watch` and `serve`'s rebuild on change (upstream's `watch`
    ## feature, on by default).
    watch: bool = true

  executable mdbook:
    discard

  build:
    setCurrentOwningPackageOverride("mdbookSource")
    try:
      let pkg = cargo_package(
        features = mdbookFeatures(
          readConfigurable[bool](SearchConfigKey),
          readConfigurable[bool](ServeConfigKey),
          readConfigurable[bool](WatchConfigKey)),
        noDefaultFeatures = true)
      discard pkg.executable("mdbook")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
