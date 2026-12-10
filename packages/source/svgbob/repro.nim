## `svgbob` from source: ASCII-art diagrams to SVG, built with cargo.
##
## Realizes `packages/interfaces/svgbob`. The crate is `svgbob_cli` and its
## binary is `svgbob_cli` too; the package's command is `svgbob`, the name
## nixpkgs renames the binary to and Homebrew links to it. The recipe
## publishes both: `svgbob`, and upstream's own `svgbob_cli`.
##
## ## What the version pins
##
## 0.7.6, upstream's newest release of the CLI crate (2025-01-27), and the
## version the pinned nixpkgs carries. The crate's SHA-256 is the `cksum`
## crates.io's index publishes for `svgbob_cli` 0.7.6, and the downloaded
## `.crate` matches it.
##
## ## What the closure needs
##
## The `.crate` ships its own `Cargo.lock` -- the tag's workspace lock still
## names the crates 0.7.5, so the published crate's lock is the one to pin.
## `cargo-vendor.manifest` beside this file pins its 106 crates.io crates
## (every one checked against the index's `cksum`), generated with:
##
##     nim r tools/cargo_vendor_manifest.nim \
##       <svgbob_cli-0.7.6>/Cargo.lock packages/source/svgbob/cargo-vendor.manifest
##
## One of them, `pin-project-lite` 0.2.15, has been yanked on crates.io
## since the lock was written. A locked build still uses the version its
## lock names, as nixpkgs' build of the same lock does, and static.crates.io
## still serves the file.
##
## No git sources, and no crate that compiles C or links a system library,
## so the toolchain is cargo, rustc and the C compiler driver rustc links
## through. nixpkgs' `svgbob` likewise has no build inputs, features or
## options to mirror; Spack has no svgbob package.
##
## Built in the cloud sandbox (V2): `repro build packages/source/svgbob
## --tool-provisioning=path` with cargo and rustc 1.97.0 vendored the
## manifest's 106 crates and built offline; `svgbob` and `svgbob_cli` both
## print `svgbob 0.7.6` and render a fixture to the same SVG document.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SvgbobVersion* = "0.7.6"
  SvgbobCrateUrl* =
    "https://static.crates.io/crates/svgbob_cli/svgbob_cli-" & SvgbobVersion &
    ".crate"
  SvgbobCrateSha256* =
    "6470b0303c95dbc84977e65e976ad730b27aaea2d1318b6f9add12c1c1da1f30"

package svgbobSource:
  versions:
    "0.7.6":
      sourceRevision = SvgbobVersion
      sourceUrl = SvgbobCrateUrl
      sourceRepository = "https://github.com/ivanceras/svgbob.git"

  fetch:
    url: SvgbobCrateUrl
    sha256: SvgbobCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The crate closure is pure Rust, so no C library is compiled; the
    # executable is still linked by a C compiler driver (below).
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable svgbob:
    discard

  executable svgbob_cli:
    discard

  build:
    setCurrentOwningPackageOverride("svgbobSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("svgbob_cli")
      # `cargo_package` has no alias slice of its own. The alias step is
      # the one autotools and meson results use for an installed binary
      # whose name is not the package's: it needs only the install edge and
      # the directory the install staged, both of which cargo's result has.
      let installed = AutotoolsPackageResult(
        installEdge: pkg.installEdge,
        installMakeEdge: pkg.installEdge,
        destdir: pkg.destdir,
        buildDir: "",
        postInstallDependencyPolicy: automaticMonitorPolicy(),
        components: pkg.components)
      discard installed.executableAlias("svgbob", "svgbob_cli")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
