## `bore` from source.
##
## bore (ekzhang/bore) forwards a local TCP port through a tunnel to a
## `bore server`, so a service on a machine behind NAT is reachable from
## outside. The crate is `bore-cli` and the command is `bore`; the package
## this recipe realizes is `bore`, the interface in `packages/interfaces/bore`.
## The crate name appears only in the fetch URL, because that is the name
## crates.io publishes under.
##
## ## What the version pins
##
## 0.6.0, upstream's latest release, the version the interface's release
## archive carries: an alternative realization of one package, not a second
## package.
##
## ## Where the digest comes from
##
## `BoreCrateSha256` is the checksum crates.io's index publishes for
## `bore-cli` 0.6.0 (its `cksum` field). The crate downloaded from
## static.crates.io on 2026-12-10 hashes to the same value.
##
## ## What the closure needs
##
## The 125 crates of the `Cargo.lock` the crate ships, all from crates.io,
## pinned in `cargo-vendor.manifest` beside this file
## (`nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`). The build is
## `--locked --offline`. No crate compiles C on Linux, so the C compiler is
## only the linker driver rustc runs.
##
## ## Prior art
##
## Nixpkgs builds the same crate (`pkgs/by-name/bo/bore-cli/package.nix`)
## with its default features and no other inputs; Spack has no bore package.
## The crate has no Cargo features to choose, so there is no option to
## mirror. Nixpkgs's plain `bore` attribute is a different program (a DNS
## query tool from the `nonymous` project) that also installs `bin/bore`,
## which is why the interface's Nix route names `bore-cli`.
##
## ## Verification
##
## Built in the cloud sandbox (V2): `repro build` in path mode on Linux
## x86_64, with Rust 1.97.0 and gcc 15.2 from the build host, the 125 crates
## vendored from the manifest beside this file and
## `cargo build --locked --offline`. The resulting binary reports
## `bore-cli 0.6.0` and links only libc and libgcc_s.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BoreVersion* = "0.6.0"
  BoreCrateUrl* =
    "https://static.crates.io/crates/bore-cli/bore-cli-" & BoreVersion &
    ".crate"
  BoreCrateSha256* =
    "4af1367da96d5aa80e51e18aa9dd463df927fb5b89c46ec0ca7f12002132a0f0"

package boreSource:
  versions:
    "0.6.0":
      sourceRevision = "v" & BoreVersion
      sourceUrl = BoreCrateUrl
      sourceRepository = "https://github.com/ekzhang/bore.git"

  fetch:
    url: BoreCrateUrl
    sha256: BoreCrateSha256
    # A `.crate` wraps its tree in one `<crate>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. Every crate of the closure declares a
    # rust-version of 1.64 or less, so the catalog's default release builds
    # it.
    "cargo >=1.94"
    "rustc >=1.94"
    when not defined(windows):
      # rustc links the executable and every build script through `cc`. On
      # the msvc target it resolves `link.exe` from the ambient MSVC
      # environment instead.
      "gcc >=11"
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar"
    "gzip"

  config:
    discard

  executable bore:
    discard

  build:
    setCurrentOwningPackageOverride("boreSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("bore")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
