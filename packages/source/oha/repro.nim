## `oha` from source: an HTTP load generator with a live terminal UI.
##
## oha sends a configurable stream of HTTP requests to a URL and shows
## throughput, latency percentiles and status codes while it runs, then
## prints a summary.
##
## ## What the version pins
##
## 1.17.0, upstream's newest release (tag `v1.17.0`). The source is the crate
## crates.io publishes, with its own `Cargo.lock`. Its SHA-256 is the
## checksum crates.io publishes for it in the registry index; the bytes
## downloaded on 2026-12-10 hash to the same value.
##
## ## TLS: rustls, no OpenSSL
##
## The recipe builds `--no-default-features --features rustls`, the feature
## set upstream's own release workflow uses, so `native-tls` and with it
## `openssl-sys` never enter the build. oha installs rustls's `aws-lc-rs`
## crypto provider itself, so `aws-lc-sys` is part of every rustls build; on
## x86_64 Linux it compiles AWS-LC with the C compiler alone (no cmake, Go or
## nasm). `AWS_LC_SYS_USE_SYSTEM=0` stops its build script from looking for
## an AWS-LC already on the build host, so the result never depends on one.
##
## Nixpkgs (`pkgs/by-name/oh/oha/package.nix`) builds the default features
## and links its own `aws-lc`, `sqlite` and jemalloc packages. This recipe
## builds the copies the crates vendor instead, as upstream's binaries do:
## the catalog has no AWS-LC package, and the vendored ones keep the closure
## to the C compiler.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins the 467 registry crates of
## the crate's `Cargo.lock`, generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The C-bearing crates
## compiled for the rustls feature set on Linux are `aws-lc-sys`, `ring`
## (through `aws-sign-v4`), `libsqlite3-sys` with its bundled SQLite, and
## `tikv-jemalloc-sys`, whose build runs jemalloc's shipped `configure`
## script and `make`. The other `-sys` crates in the lock (`openssl-sys`,
## `zstd-sys` and the platform ones) are not built here.
##
## ## Options
##
## Upstream's optional Cargo features, both off by default as in upstream's
## `Cargo.toml` and in Nixpkgs. Spack has no oha package.
##
## * `http3`: HTTP/3 over QUIC (`quinn`, `h3`). Upstream marks it
##   experimental.
## * `vsock`: connect through a Linux `AF_VSOCK` socket (`--vsock-addr`).
##   Upstream's Linux release binary enables it.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10, with `repro build
## --tool-provisioning=path` (rustc and cargo 1.97, gcc 15.2): the
## executable it installed answered `oha --version` with `oha 1.17.0` and
## links only libc, libm and libgcc_s. The build graph itself did not run
## to completion there: the engine stopped after the cargo step each time,
## before recording it, so a completed `repro build` is still to be seen.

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
  OhaBuildEnv* = @[
    # Build the vendored AWS-LC; never link one found on the build host.
    ("AWS_LC_SYS_USE_SYSTEM", "0"),
  ]

func ohaFeatures*(http3 = false; vsock = false): seq[string] =
  ## The Cargo features of a build, always on top of
  ## `--no-default-features`: rustls, then the options that are on.
  result = @["rustls"]
  if http3:
    result.add("http3")
  if vsock:
    result.add("vsock")

proc ohaRequestedFeatures*(): seq[string] =
  ## The features this build asks for, from the `config:` options. Read
  ## through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  ohaFeatures(http3 = readConfigurable[bool](OhaHttp3ConfigKey),
              vsock = readConfigurable[bool](OhaVsockConfigKey))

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
    # The C compiler of `aws-lc-sys`, `ring`, the bundled SQLite and
    # jemalloc, and rustc's linker driver.
    "gcc >=11"
    # jemalloc's `configure` and its Makefile.
    "make"
    "sed"
    "grep"
    "awk"
    # A `.crate` is a gzipped tarball: the fetch and the vendor step run
    # `tar`, which executes `gzip`.
    "tar"
    "gzip"

  config:
    ## HTTP/3 support (upstream's experimental `http3` feature).
    http3: bool = false
    ## `AF_VSOCK` transport (upstream's `vsock` feature).
    vsock: bool = false

  executable oha:
    discard

  build:
    setCurrentOwningPackageOverride("ohaSource")
    try:
      let pkg = cargo_package(
        features = ohaRequestedFeatures(),
        noDefaultFeatures = true,
        extraEnv = OhaBuildEnv)
      discard pkg.executable("oha")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
