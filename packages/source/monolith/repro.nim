## `monolith` from source.
##
## monolith (Y2Z/monolith) saves a web page as one self-contained HTML file:
## it fetches the page and embeds its stylesheets, scripts, images and fonts
## as data URLs. The crate and the command are both `monolith`.
##
## ## What the version pins
##
## 2.12.0, upstream's latest release, the version the interface's release
## binary carries.
##
## ## Where the digest comes from
##
## `MonolithCrateSha256` is the checksum crates.io's index publishes for
## `monolith` 2.12.0 (its `cksum` field). The crate downloaded from
## static.crates.io on 2026-12-10 hashes to the same value.
##
## ## Features
##
## Upstream's default, `cli`: the `monolith` command. `gui` (the
## `monolith-gui` window, through egui and a windowing stack) stays off, as
## in Nixpkgs; its crates are in the lock file but are never compiled, and
## they are also the only ones that declare a newer Rust (1.95) than the
## catalog's default release. `vendored-openssl` is an empty feature upstream
## keeps only for compatibility.
##
## ## TLS: rustls on AWS-LC, compiled from the crate
##
## monolith 2.12.0 fetches over rustls, whose crypto provider is
## `aws-lc-rs`; it links no OpenSSL (2.10 did, and Nixpkgs replaced its
## `openssl` input with AWS-LC when it moved to 2.12.0). `aws-lc-sys` builds
## the AWS-LC sources it ships with the `cc` crate, so the build needs a C
## compiler and neither cmake nor an assembler: on x86_64 Linux the crate
## carries its assembly and its Rust bindings pregenerated. Nixpkgs links a
## system AWS-LC instead (`AWS_LC_SYS_USE_SYSTEM`); the catalog has no
## AWS-LC package, so this recipe asks for the bundled build explicitly
## (`AWS_LC_SYS_USE_SYSTEM=0`, which also keeps a host AWS-LC from being
## picked up) and for the `cc` builder (`AWS_LC_SYS_CMAKE_BUILDER=0`), so a
## missing C compiler fails the build instead of sending it to cmake. The
## executable links no TLS library at run time; reqwest's `rustls` feature
## verifies through `rustls-platform-verifier`, which on Linux loads the
## host's CA certificates.
##
## ## Prior art
##
## Nixpkgs: `pkgs/by-name/mo/monolith/package.nix`, default features, as
## above. Spack has no monolith package.
##
## ## The dependency closure
##
## The 463 crates of the `Cargo.lock` the crate ships, all from crates.io,
## pinned in `cargo-vendor.manifest` beside this file
## (`nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`); most of them are
## the `gui` feature's. The build is `--locked --offline`.
##
## ## Verification
##
## Built in the cloud sandbox (V2): `repro build` in path mode on Linux
## x86_64, with Rust 1.97.0 and gcc 15.2 from the build host, the 463 crates
## vendored from the manifest beside this file and
## `cargo build --locked --offline`, AWS-LC compiled by `aws-lc-sys` with the
## C compiler alone. The resulting binary reports `monolith 2.12.0` and links
## only libc, libm and libgcc_s.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MonolithVersion* = "2.12.0"
  MonolithCrateUrl* =
    "https://static.crates.io/crates/monolith/monolith-" & MonolithVersion &
    ".crate"
  MonolithCrateSha256* =
    "5ff4ddaa02a3548c9b22ecb0fede93109eb9b6e4003858f9d131db4b32b8c354"

proc monolithBuildEnv*(): seq[(string, string)] =
  ## How `aws-lc-sys` builds: from its own sources, with the `cc` crate.
  @[
    ("AWS_LC_SYS_USE_SYSTEM", "0"),
    ("AWS_LC_SYS_CMAKE_BUILDER", "0"),
  ]

package monolithSource:
  versions:
    "2.12.0":
      sourceRevision = "v" & MonolithVersion
      sourceUrl = MonolithCrateUrl
      sourceRepository = "https://github.com/Y2Z/monolith.git"

  fetch:
    url: MonolithCrateUrl
    sha256: MonolithCrateSha256
    # A `.crate` wraps its tree in one `<crate>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate is edition 2024 (Rust 1.85);
    # among the crates the `cli` feature compiles, none declares more than
    # the catalog's default release.
    "cargo >=1.94"
    "rustc >=1.94"
    # `aws-lc-sys` and `ring` compile C through the `cc` crate, and rustc
    # links through `cc`.
    "gcc >=11"
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar"
    "gzip"

  config:
    discard

  executable monolith:
    discard

  build:
    setCurrentOwningPackageOverride("monolithSource")
    try:
      let pkg = cargo_package(extraEnv = monolithBuildEnv())
      discard pkg.executable("monolith")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
