## `dufs` from source: a file server for a directory, with uploads, search,
## WebDAV, range requests, access control and optional TLS.
##
## Built in the cloud sandbox (V2): `repro build packages/source/dufs`
## (PATH tool profile, rustc 1.97) produced a `dufs` reporting `dufs 0.47.0`
## and linking no OpenSSL. A file it served was downloaded intact by this
## catalog's `aria2c`.
##
## ## Source
##
## dufs 0.47.0, upstream's newest release, from its crates.io package. Its
## SHA-256 is the checksum crates.io publishes for the version, and the
## downloaded bytes match it. The `.crate` carries the release's
## `Cargo.lock` unchanged, which is what `cargo-vendor.manifest` beside
## this file pins: 311 crates.io dependencies, each by the checksum the
## lockfile records.
##
## ## Features
##
## upstream's default feature set is `tls`: tokio-rustls with the `ring`
## provider. dufs has no OpenSSL backend. `ring` is the one dependency
## that compiles C (through the `cc` crate), hence the C compiler.
## (The test suite's dev-dependencies would add aws-lc-sys, which needs
## cmake; this recipe builds the release binary only, so it does not.)
##
## Upstream's main branch has four access-control fixes made after 0.47.0
## and not yet released (digest-auth replay, recursive delete or move of
## directories holding restricted paths, `index.html` permissions in render
## modes, and symbolic links in path authorization). Users relying on `-a`
## access rules should know this release predates them.
##
## Prior art: nixpkgs (`pkgs/by-name/du/dufs`) builds the default features
## with no extra build inputs; Spack has no dufs package.
##
## ## Configuration
##
## `tls` (on, upstream's default) builds the `tls` feature; off, the build
## passes `--no-default-features` and serves plain HTTP only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DufsVersion* = "0.47.0"
  DufsCrateUrl* = "https://static.crates.io/crates/dufs/dufs-" &
    DufsVersion & ".crate"
  DufsCrateSha256* =
    "9b018685b1843d30d6fa75be02062e3356d7821b1cd65ca0bc45a6c5f71c463b"
  DufsTlsConfigKey* = "package.dufsSource.tls"

proc dufsTlsRequested*(): bool =
  ## Whether this build asks for the `tls` feature: the `tls`
  ## configurable, on unless overridden.
  readConfigurable[bool](DufsTlsConfigKey)

package dufsSource:
  versions:
    "0.47.0":
      sourceRevision = "v" & DufsVersion
      sourceUrl = DufsCrateUrl
      sourceRepository = "https://github.com/sigoden/dufs.git"

  fetch:
    url: DufsCrateUrl
    sha256: DufsCrateSha256
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `ring` compiles C through the `cc` crate, and rustc links through
    # `cc` from PATH.
    "gcc >=11"

  config:
    tls: bool = true

  executable dufs:
    discard

  build:
    setCurrentOwningPackageOverride("dufsSource")
    try:
      let pkg = cargo_package(noDefaultFeatures = not dufsTlsRequested())
      discard pkg.executable("dufs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
