## `oha` from source: an HTTP load generator with a live TUI.
##
## Upstream is `hatoo/oha` (MIT). The crate on crates.io and the command are
## both `oha`; the package this recipe realizes is
## `packages/interfaces/oha`.
##
## ## What the version and the digest pin
##
## 1.17.0, the latest stable release (tag `v1.17.0`) and the version
## nixpkgs carries. The `.crate` SHA-256 below is the checksum crates.io's
## index publishes for `oha 1.17.0`; the downloaded crate was hashed and
## matched it (2026-12-10). The crate needs rustc 1.88 or newer
## (`rust-version`, edition 2024).
##
## ## TLS: rustls, not OpenSSL
##
## The crate's default feature is `rustls`, with `aws-lc-rs` as its crypto
## provider, and this recipe keeps it. That is why no OpenSSL is linked and
## `buildDeps:` is empty: the alternative `native-tls` feature would link
## the system OpenSSL and is not offered here.
##
## ## What the closure needs
##
## 467 crates, vendored from the manifest beside this file, which
## `tools/cargo_vendor_manifest.nim` generated from the `Cargo.lock` inside
## the crate. Unlike the other network tools in the catalog, four of them
## compile C on x86_64-linux-gnu through the `cc` crate: `aws-lc-sys` (the
## rustls crypto provider), `ring`, `libsqlite3-sys` (the `bundled` SQLite
## that `rusqlite` uses for `--db-url`) and `tikv-jemalloc-sys`, whose build
## script runs jemalloc's own `configure` and `make`. Hence `gcc` and `make`
## below.
##
## ## Options
##
## * `http3` (off): upstream's `http3` feature, HTTP/3 over QUIC (quinn).
## * `vsock` (off): upstream's `vsock` feature, load-testing a VM over
##   `AF_VSOCK` (Linux only).
## * `lto` (off): fat LTO with one codegen unit, what nixpkgs sets through
##   `CARGO_PROFILE_RELEASE_LTO` and `CARGO_PROFILE_RELEASE_CODEGEN_UNITS`.
##   Off by default here, unlike nixpkgs, because it multiplies the link
##   time of a 467-crate closure; upstream's plain `release` profile, which
##   this recipe builds, does not use it either.
##
## Each feature is upstream's own and adds no crate to the vendored closure
## (the lockfile already carries the optional ones). Nixpkgs builds the
## default features only, and Spack has no package.
##
## ## Nixpkgs prior art
##
## `pkgs/by-name/oh/oha/package.nix` builds the same release with default
## features and lists `openssl`, `aws-lc`, `sqlite`, `zstd` and
## `rust-jemalloc-sys` as build inputs. With the default features none of
## them is linked from the system: `aws-lc-sys`, `libsqlite3-sys` (bundled)
## and `tikv-jemalloc-sys` compile their own C, which is what this recipe
## lets them do.
##
## Not built: checked by its contract test only (V1).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OhaVersion* = "1.17.0"
  OhaCrateUrl* =
    "https://static.crates.io/crates/oha/oha-" & OhaVersion & ".crate"
  OhaCrateSha256* =
    "1834b53cbc3892b98ecbe97ac0cfe4ed3f9d22285341f846f86002d76fdc2aa8"

  OhaHttp3ConfigKey* = "package.ohaSource.http3"
  OhaVsockConfigKey* = "package.ohaSource.vsock"
  OhaLtoConfigKey* = "package.ohaSource.lto"

func ohaCargoFeatures*(http3 = false; vsock = false): seq[string] =
  ## The cargo features on top of upstream's default (`rustls`).
  if http3:
    result.add("http3")
  if vsock:
    result.add("vsock")

func ohaCargoEnv*(lto = false): seq[(string, string)] =
  ## The release-profile overrides nixpkgs uses, when `lto` is on.
  if lto:
    result.add(("CARGO_PROFILE_RELEASE_LTO", "fat"))
    result.add(("CARGO_PROFILE_RELEASE_CODEGEN_UNITS", "1"))

proc ohaRequestedFeatures*(): seq[string] =
  ## The features this build asks for, read from the configurables. Read
  ## through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  ohaCargoFeatures(
    http3 = readConfigurable[bool](OhaHttp3ConfigKey),
    vsock = readConfigurable[bool](OhaVsockConfigKey))

proc ohaRequestedEnv*(): seq[(string, string)] =
  ohaCargoEnv(lto = readConfigurable[bool](OhaLtoConfigKey))

package ohaSource:
  versions:
    "1.17.0":
      sourceRevision = "v" & OhaVersion
      sourceUrl = OhaCrateUrl
      sourceRepository = "https://github.com/hatoo/oha.git"

  fetch:
    url: OhaCrateUrl
    sha256: OhaCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # The C compiler of `aws-lc-sys`, `ring`, `libsqlite3-sys` and
    # `tikv-jemalloc-sys`, and the driver rustc links the executable
    # through.
    "gcc >=11"
    # `tikv-jemalloc-sys` runs jemalloc's `configure` and then `make`.
    "make"
    # The vendor step unpacks each `.crate` (gzip tarballs; tar execs gzip).
    "tar"
    "gzip"

  config:
    ## Build upstream's `http3` feature (HTTP/3 over QUIC). Off by default,
    ## as upstream's default feature set has it.
    http3: bool = false

    ## Build upstream's `vsock` feature (`AF_VSOCK` targets, Linux only).
    ## Off by default, as upstream's default feature set has it.
    vsock: bool = false

    ## Fat LTO with one codegen unit, as nixpkgs builds it. Off by default
    ## to keep the link time of the 467-crate closure bounded.
    lto: bool = false

  executable oha:
    discard

  build:
    setCurrentOwningPackageOverride("ohaSource")
    try:
      let pkg = cargo_package(
        features = ohaRequestedFeatures(),
        extraEnv = ohaRequestedEnv())
      discard pkg.executable("oha")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
