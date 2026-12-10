## `xh` from source.
##
## xh sends HTTP requests with HTTPie's command-line syntax
## (ducaale/xh). This recipe realizes the `xh` interface
## (`packages/interfaces/xh`) by building the same release that interface's
## archive provides.
##
## ## What the version pins
##
## 0.26.3, upstream's newest release, fetched as the crate crates.io
## publishes (it declares `rust-version = "1.85.0"`). The SHA-256 is the
## checksum the crates.io registry index records for `xh 0.26.3`; the
## downloaded crate matched it.
##
## ## TLS: rustls by default, OpenSSL only on request
##
## Upstream's default features are `rustls`, `network-interface` and
## `online-tests` (the last only gates tests), so a default build speaks TLS
## through rustls with the aws-lc-rs crypto provider and links no OpenSSL.
## That is what this recipe builds. The `nativeTls` variant (off by default)
## adds upstream's `native-tls` feature, which xh uses for `--native-tls`
## and for TLS versions older than 1.2. Turning it on also brings in the
## catalog's `openssl` and `pkg-config`, and sets `OPENSSL_NO_VENDOR=1` so
## `openssl-sys` links that OpenSSL rather than building its own.
##
## nixpkgs offers the same choice as `withNativeTls`, but defaults it to
## `true`; this recipe defaults it to `false` so the default xh carries one
## TLS stack, the one upstream's own release archives ship.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## crate's `Cargo.lock` (373, the largest closure among these text tools),
## generated with `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The
## build is `--locked --offline`. With the default features the C-bearing
## crates that build on Linux x86_64 are `aws-lc-sys` (rustls's crypto) and
## `onig_sys` (syntect's regex engine, built from its bundled Oniguruma),
## both through the `cc` crate, which is what `gcc` is for. `openssl-sys`
## and `ring` are in the lockfile but not in the default build graph.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/xh/xh/package.nix`: `withNativeTls ? true`,
## `buildFeatures = lib.optional withNativeTls "native-tls"`,
## `OPENSSL_NO_VENDOR = 1`, links its system aws-lc and oniguruma, installs
## completions, the man page and an `xhs` alias, and turns tests off (they
## need the network). This recipe installs the `xh` command only. Spack has
## no xh package.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/xh --tool-provisioning=path` with the engine of reprobuild
## 0.2.38, rustc and cargo 1.99 and gcc 16.2 from nixpkgs on PATH, default
## configuration. The built command's `--version` answered `xh 0.26.3`, with
## `-native-tls +rustls`, and the executable links no libssl or libcrypto.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  XhVersion* = "0.26.3"
  XhCrateUrl* =
    "https://static.crates.io/crates/xh/xh-" & XhVersion & ".crate"
  XhCrateSha256* =
    "4e9ad05064097eb3dfe40b0644ed723f295cf01c6dffba0a691cd2ae9a6f4066"
  XhNativeTlsFeature* = "native-tls"

proc xhFeatures*(nativeTls: bool): seq[string] =
  ## The cargo features added on top of upstream's defaults.
  if nativeTls: @[XhNativeTlsFeature] else: @[]

proc xhEnv*(nativeTls: bool): seq[(string, string)] =
  ## With native TLS, `openssl-sys` links the catalog's OpenSSL instead of
  ## building a vendored copy.
  if nativeTls: @[("OPENSSL_NO_VENDOR", "1")] else: @[]

package xhSource:
  versions:
    "0.26.3":
      sourceRevision = "v" & XhVersion
      sourceUrl = XhCrateUrl
      sourceRepository = "https://github.com/ducaale/xh.git"

  fetch:
    url: XhCrateUrl
    sha256: XhCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `aws-lc-sys` and `onig_sys` compile C through the `cc` crate, and
    # rustc links the executable through `cc`.
    "gcc >=11"
    if nativeTls.value:
      # `openssl-sys` finds OpenSSL through pkg-config.
      "pkg-config"

  buildDeps:
    if nativeTls.value:
      "openssl >=3.0"

  config:
    ## Also build upstream's `native-tls` feature (OpenSSL), for
    ## `--native-tls` and TLS older than 1.2. rustls stays the default
    ## backend either way.
    nativeTls: variant bool = false

  executable xh:
    discard

  build:
    setCurrentOwningPackageOverride("xhSource")
    try:
      let pkg = cargo_package(features = xhFeatures(nativeTls.value),
        extraEnv = xhEnv(nativeTls.value))
      discard pkg.executable("xh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    if nativeTls.value:
      "openssl >=3.0"
