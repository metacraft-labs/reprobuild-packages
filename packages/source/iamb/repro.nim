## `iamb` from source: the Matrix client, through the `from-source-cargo`
## shape.
##
## ## What the version pins
##
## 0.13.1 (2026-10-21), upstream's newest release, as the `iamb` crate on
## crates.io. The SHA-256 is the checksum the crates.io index publishes for
## `iamb 0.13.1`; the crate downloaded from static.crates.io hashes to it.
## Its `.cargo_vcs_info.json` names commit
## 27d14da212126d17bc34b82bda0b765c6aafdfc2, the commit the `v0.13.1` tag
## points at, and its `Cargo.lock` is byte-identical to the tag's. The crate
## declares `rust-version = "1.96"`, which the catalog's `rustc` 1.97.1
## satisfies and its 1.94.0 does not, hence the ranges below.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the crate's
## `Cargo.lock` (774, all from crates.io; none from git), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## ## Features, and the C in the closure
##
## Upstream's default features, as nixpkgs builds it: `bundled`
## (`matrix-sdk/bundled-sqlite`, SQLite compiled into the executable) and
## `desktop` (notifications over D-Bus through the pure-Rust `zbus`, and the
## clipboard through `arboard`, which speaks X11 and Wayland in Rust, so no
## libX11 or libwayland is linked). TLS is rustls on `aws-lc-rs`; the
## closure has no OpenSSL at all.
##
## Crates in the build compile C and assembly through the `cc` crate, which
## is why a C compiler is declared: `libsqlite3-sys` (the bundled SQLite
## amalgamation), `aws-lc-sys` (AWS-LC) and `blake3` (its SIMD kernels).
## `aws-lc-sys` first looks for an installed AWS-LC through `OPENSSL_DIR`
## and pkg-config; `AWS_LC_SYS_USE_SYSTEM=0` turns that search off, so the
## build compiles the bundled AWS-LC whatever the build host has installed.
## This is a deviation from nixpkgs, which links its own `aws-lc` and passes
## `sqlite` as a build input: the catalog has no AWS-LC package, and the
## bundled SQLite is upstream's default.
##
## ## The version stamp
##
## Upstream's `build.rs` asks git for the commit (`vergen-gitcl`) and
## `iamb --version` prints it after the version. The crate carries no
## `.git`, and the directory above it is this catalog's own checkout, so
## left alone the stamp would be this repository's commit. `VERGEN_GIT_SHA`
## set in the environment replaces the git query, and the recipe sets it to
## the tag's commit, which is what upstream's own release builds print.
##
## ## Options
##
## Neither nixpkgs nor Spack (which has no iamb package) exposes a build
## option. Upstream's optional features (`chafa-dyn` and `chafa-static` for
## image previews through libchafa, `max_level_*` to compile logging out)
## stay off, as in nixpkgs, so the recipe has none.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IambVersion* = "0.13.1"
  IambCrateUrl* =
    "https://static.crates.io/crates/iamb/iamb-" & IambVersion & ".crate"
  IambCrateSha256* =
    "5ba93cc38cac9d8cb5026370be671378dcfa06ab3759794d18053ee184de4a35"
  IambTagCommit* = "27d14da212126d17bc34b82bda0b765c6aafdfc2"
  IambBuildEnv* = [
    ("VERGEN_GIT_SHA", IambTagCommit),
    ("AWS_LC_SYS_USE_SYSTEM", "0"),
  ]

package iambSource:
  versions:
    "0.13.1":
      sourceRevision = "v" & IambVersion
      sourceUrl = IambCrateUrl
      sourceRepository = "https://github.com/ulyssa/iamb.git"

  fetch:
    url: IambCrateUrl
    sha256: IambCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # `rust-version = "1.96"` in the crate's manifest.
    "cargo >=1.96"
    "rustc >=1.96"
    when not defined(windows):
      # `libsqlite3-sys` and `aws-lc-sys` compile C through the `cc` crate.
      # On the msvc target `cc` resolves `cl.exe` from the ambient MSVC
      # environment instead.
      "gcc >=11"

  config:
    discard

  executable iamb:
    discard

  build:
    setCurrentOwningPackageOverride("iambSource")
    try:
      let pkg = cargo_package(extraEnv = @IambBuildEnv)
      discard pkg.executable("iamb")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
