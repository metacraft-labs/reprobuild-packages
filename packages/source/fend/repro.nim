## `fend` from source.
##
## fend is an arbitrary-precision, unit-aware calculator
## (https://github.com/printfn/fend). The crate `fend` is the command-line
## program and `fend-core` the library it drives; the package this recipe
## realizes is `fend` (`packages/interfaces/fend`), and the one command it
## installs is `fend`.
##
## ## What the version pins
##
## 1.5.9, the latest release (2026-10-21, tag `v1.5.9`) and the version the
## interface's release archive pins. The SHA-256 of the crate is the one
## crates.io publishes in its index (`cksum`) for `fend` 1.5.9; the crate
## downloaded from static.crates.io hashes to it.
##
## ## Features: no network
##
## Built with `--no-default-features`. Upstream's only default feature is
## `rustls`, which pulls in `reqwest` and a TLS stack for one purpose:
## downloading currency exchange rates when an expression names a currency.
## Without it the build is pure Rust, nothing in the closure compiles C, and
## a currency conversion fails with an error instead of reaching the
## network. Unit, number and date arithmetic are unaffected.
##
## Prior art: Nixpkgs (`pkgs/by-name/fe/fend/package.nix`) builds the same
## version from the git tag with the default features, so its binary
## carries the HTTP client and the aws-lc TLS library; it also renders a
## man page with pandoc from the repository's `documentation/` directory and
## installs a desktop entry. This recipe departs from it on purpose: the
## exchange-rate client is left out as above, and the crate does not ship
## `documentation/`, so there is no man page to render. Spack has no
## package for fend.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `Cargo.lock` the crate ships (199), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. Cargo resolves
## against the whole lockfile; with the default features off, 38 of those
## crates are compiled. The build is `--locked --offline`.
##
## `gcc` is the C driver rustc links the executable through; no crate in the
## compiled set builds C.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## --tool-provisioning=path` with the engine of reprobuild 053c9e1, cargo and
## rustc 1.97 and gcc 15.2 installs `fend` in 216 s; `fend --version` answers
## 1.5.9, `fend '3 ft to m'` prints `0.9144 m`, and `1 USD to EUR` fails
## with fend's "internet access has been disabled in this build" error. The
## closure declares at most `rust-version` 1.88.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FendVersion* = "1.5.9"
  FendCrateUrl* =
    "https://static.crates.io/crates/fend/fend-" & FendVersion & ".crate"
  FendCrateSha256* =
    "edd000fa0a26c69cb4eebe01e12ac0d9f3170859f0a93d953509d427da5cc132"
  FendSourceRepository* = "https://github.com/printfn/fend.git"

package fendSource:
  versions:
    "1.5.9":
      sourceRevision = "v" & FendVersion
      sourceUrl = FendCrateUrl
      sourceRepository = FendSourceRepository

  fetch:
    url: FendCrateUrl
    sha256: FendCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # The C driver rustc links the executable through.
    "gcc >=11"

  config:
    discard

  executable fend:
    discard

  build:
    setCurrentOwningPackageOverride("fendSource")
    try:
      # The default `rustls` feature is the exchange-rate HTTP client and
      # nothing else; see the header.
      let pkg = cargo_package(noDefaultFeatures = true)
      discard pkg.executable("fend")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
