## `gitoxide` from source: the `gix` and `ein` commands.
##
## gitoxide is a git implementation in Rust. One build of the `gitoxide`
## crate produces both commands: `gix`, the plumbing, and `ein`, the
## porcelain. Neither runs the `git` executable to do its work.
##
## ## Provenance
##
## 0.62.0, the latest release (tag `v0.62.0`, published to crates.io on
## 2026-11-22). The source is the crates.io `.crate`. Its SHA-256 is the
## `cksum` that crates.io's index publishes for 0.62.0, and the bytes
## downloaded on 2026-12-10 hash to the same value. Built in the cloud
## sandbox (V2) on 2026-12-10: a path-mode build with the host's cargo and
## rustc 1.97.0 and GCC 15.2.0, whose `gix --version` printed `gix 0.62.0`
## and `ein --version` `ein 0.62.0`. Both executables need only libc, libm
## and libgcc_s, `aws-lc-sys` reported building AWS-LC with the C compiler
## rather than CMake, and the built `gix` listed a remote's refs over HTTPS.
##
## ## Features: `max-pure`
##
## The default feature set, `max`, speaks HTTP through curl and OpenSSL and
## compiles a bundled SQLite for the `query` and `corpus` tools. This recipe
## builds `max-pure` alone (`--no-default-features --features max-pure`),
## the set upstream builds its own Linux release archives with: HTTP goes
## through reqwest and rustls, zlib, SHA-1 and SHA-256 are pure Rust, and
## the two SQLite tools are left out. Nixpkgs (`pkgs/by-name/gi/gitoxide`)
## builds the default `max` against its curl, OpenSSL and SQLite; this
## recipe needs none of the three. Spack has no gitoxide package.
##
## `max-pure` still compiles C. rustls takes its cryptography from
## aws-lc-rs, and `aws-lc-sys` compiles AWS-LC (C, and assembly on x86_64)
## with the `cc` crate, so the build needs a C compiler and `ar`; the
## catalog's gcc provides both. Upstream's `Cargo.toml` still describes
## `max-pure` as needing no C compiler; its README says it does. The `cmake`
## crate is compiled as a build dependency of `aws-lc-sys`, but on Linux
## that build script takes its `cc` path and never runs a cmake executable,
## so cmake is not a dependency. `AWS_LC_SYS_USE_SYSTEM=0` turns off its
## search for an AWS-LC already installed on the build host (`OPENSSL_DIR`,
## pkg-config): AWS-LC is always compiled from the vendored source and
## linked statically.
##
## ## The version stamp
##
## `build.rs` runs `git describe --match=v*.*.*` and stamps the answer into
## `--version`. The extracted crate sits inside this catalog's checkout, so
## the cargo steps run with `GIT_DIR` pointing at no repository: the probe
## fails, `build.rs` falls back to the crate's version, and the commands
## report `gix 0.62.0` and `ein 0.62.0`.
##
## ## What is not built, and what the commands need
##
## There are no man pages. The shell completions are printed by the
## binaries (`gix completions --shell <shell>`, likewise `ein`) rather than
## installed. HTTPS clones and fetches verify against the system's CA
## certificates (`SSL_CERT_FILE`, `SSL_CERT_DIR` or the usual locations).
##
## ## The closure
##
## `cargo-vendor.manifest` pins the 474 crates of the crate's own
## `Cargo.lock`, generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/gitoxide/cargo-vendor.manifest
##
## Cargo resolves the whole lock whatever the features, so the curl,
## OpenSSL and SQLite crates of `max` are vendored although none of them is
## compiled.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitoxideVersion* = "0.62.0"
  GitoxideCrateUrl* =
    "https://static.crates.io/crates/gitoxide/gitoxide-" & GitoxideVersion &
    ".crate"
  GitoxideCrateSha256* =
    "8228302aeef47de75dff171e584b50358f520beac0dad916adaccec7c9f8cdb6"
  GitoxideFeatures* = @["max-pure"]
    ## Upstream's pure-Rust set, which its Linux release archives use (see
    ## the header).
  GitoxideNoDefaultFeatures* = true
    ## Leaves out `max` and with it curl, OpenSSL and SQLite.
  GitoxideEnv* = @[
    ("GIT_DIR", "/dev/null"),
    ("AWS_LC_SYS_USE_SYSTEM", "0"),
  ]
    ## `GIT_DIR` makes `build.rs`'s `git describe` find no repository, so no
    ## enclosing checkout's tag reaches `--version`. `AWS_LC_SYS_USE_SYSTEM`
    ## keeps `aws-lc-sys` on its vendored AWS-LC.

package gitoxideSource:
  versions:
    "0.62.0":
      sourceRevision = "v" & GitoxideVersion
      sourceUrl = GitoxideCrateUrl
      sourceRepository = "https://github.com/GitoxideLabs/gitoxide.git"

  fetch:
    url: GitoxideCrateUrl
    sha256: GitoxideCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate declares rust-version 1.95,
    # as do the parking_lot, lock_api and faster-hex versions it locks.
    "cargo >=1.95"
    "rustc >=1.95"
    when not defined(windows):
      # `aws-lc-sys` compiles AWS-LC with `cc` and archives it with `ar`,
      # and rustc links the executables through `cc` from PATH on gnu and
      # darwin targets. On the msvc target both come from the ambient MSVC
      # environment.
      "gcc >=11"

  config:
    discard

  executable gix:
    discard

  executable ein:
    discard

  build:
    setCurrentOwningPackageOverride("gitoxideSource")
    try:
      let pkg = cargo_package(
        features = GitoxideFeatures,
        noDefaultFeatures = GitoxideNoDefaultFeatures,
        extraEnv = GitoxideEnv)
      discard pkg.executable("gix")
      discard pkg.executable("ein")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
