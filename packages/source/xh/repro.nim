## `xh` from source.
##
## xh, the HTTP request command (ducaale/xh), a fast HTTPie-compatible
## client. The crate, the command and the package are all `xh`.
##
## ## What the version pins
##
## 0.26.3, upstream's newest tag and its newest crates.io release. The
## digest below is the checksum crates.io publishes for `xh-0.26.3.crate`,
## and the downloaded bytes matched it.
##
## ## TLS: rustls, no OpenSSL
##
## The build uses upstream's default features (`rustls`,
## `network-interface`, and the test-only `online-tests`). TLS is rustls
## with its default `aws-lc-rs` crypto provider; `native-tls`, and with it
## OpenSSL, is not compiled. Nixpkgs instead builds with
## `withNativeTls ? true`, linking OpenSSL, and links its own `aws-lc` and
## `oniguruma`. This recipe does not offer that option: the point of the
## rustls build is a closure without OpenSSL.
##
## ## What the closure needs
##
## 373 crates.io crates. Two of them compile C through the `cc` crate:
##
## * `aws-lc-sys` 0.46, the rustls crypto provider. On x86_64 Linux it
##   ships pregenerated bindings and assembly, so its `cc` builder compiles
##   C and needs neither CMake, NASM, Perl, Go nor bindgen.
##   `AWS_LC_SYS_CMAKE_BUILDER=0` pins that choice, so a host that happens
##   to have `cmake` on PATH cannot switch the build to the CMake route.
## * `onig_sys`, the regex engine of `syntect`'s highlighter, which
##   compiles its bundled Oniguruma.
##
## `openssl-sys` is in the lockfile for the `native-tls` feature, which this
## build does not enable, so it never compiles.
##
## Prior art: Nixpkgs `pkgs/by-name/xh/xh/package.nix` (0.26.3, see TLS
## above; it also adds an `xhs` alias, which this recipe does not). Spack
## has no `xh` package.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (cargo and rustc 1.97.0, gcc 15.2) took 423 s;
## the built command reported `xh 0.26.3 -native-tls +rustls`, and the
## executable links no libssl or libcrypto and completed an HTTPS request.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  XhVersion* = "0.26.3"
  XhCrateUrl* =
    "https://static.crates.io/crates/xh/xh-" & XhVersion & ".crate"
  XhCrateSha256* =
    "4e9ad05064097eb3dfe40b0644ed723f295cf01c6dffba0a691cd2ae9a6f4066"
  XhEnv* = @[
    # Build aws-lc with the `cc` crate, never with CMake.
    ("AWS_LC_SYS_CMAKE_BUILDER", "0"),
  ]

package xhSource:
  versions:
    "0.26.3":
      sourceRevision = "v" & XhVersion
      sourceUrl = XhCrateUrl
      sourceRepository = "https://github.com/ducaale/xh.git"

  fetch:
    url: XhCrateUrl
    sha256: XhCrateSha256
    # A `.crate` is a gzipped tar whose single top-level directory is
    # `<name>-<version>`.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # `aws-lc-sys` and `onig_sys` compile C through the `cc` crate, and
      # rustc links the executable through `cc` from PATH. On the msvc
      # target `cc` resolves `cl.exe` from the ambient MSVC environment, so
      # this entry would be an unused install there.
      "gcc >=11"

  config:
    discard

  executable xh:
    discard

  build:
    setCurrentOwningPackageOverride("xhSource")
    try:
      let pkg = cargo_package(extraEnv = XhEnv)
      discard pkg.executable("xh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
