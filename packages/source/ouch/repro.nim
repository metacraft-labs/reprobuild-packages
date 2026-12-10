## ouch built from its crates.io release.
##
## ouch ("Obvious Unified Compression Helper") compresses, decompresses and
## lists archives in one command that picks the format from the file name:
## tar, zip, 7z and rar archives, and gzip, bzip2, bzip3, xz, lzma, lz4,
## snappy, brotli and zstd streams, alone or stacked (`.tar.zst`).
##
## Source: the `ouch` 0.8.3 crate on crates.io, the release upstream tags on
## GitHub. Its SHA-256 is the checksum the crates.io index publishes for the
## crate, and the downloaded bytes match it (2026-12-10). The closure is the
## crate's own `Cargo.lock`, pinned crate by crate in `cargo-vendor.manifest`
## (246 crates) and built `--locked --offline` with the catalog's cargo and
## rustc.
##
## Built in the cloud sandbox (V2): `repro build packages/source/ouch
## --tool-provisioning=path`, then `ouch --version` and a compress /
## decompress round trip.
##
## ## The compression libraries
##
## Every codec is compiled from source inside this build. zlib, bzip2 and xz
## come from pure Rust crates in 0.8.3 (`zlib-rs` through upstream's
## `use_zlib` feature, `libbz2-rs-sys`, `lzma-rust2`); the lock file has no
## `libz-sys`, `bzip2-sys` or `lzma-sys`, so `--locked` cannot switch them to
## C libraries. zstd is C: `zstd-sys` compiles the zstd 1.5.7 sources it
## carries, pinned with the crate in the manifest, with `ZSTD_MULTITHREAD`
## (the `zstdmt` feature ouch asks for).
##
## It does not link the catalog's `zstd`. ouch asks zstd for worker threads
## when it compresses, and zstd-sys's `pkg-config` feature links `libzstd.a`
## whenever pkg-config's directory has one. The `zstd` recipe builds with
## upstream's Makefile, whose static library is single-threaded by default
## (its shared one is multi-threaded), so ouch would refuse every `.zst`
## compression. nixpkgs links its zstd through pkg-config without this
## problem because its zstd is a CMake build with threads and no static
## library.
##
## ## Prior art and options
##
## nixpkgs `pkgs/by-name/ou/ouch/package.nix` (0.8.3) builds with no default
## features and `use_zlib`, `use_zstd_thin`, `bzip3` and `zstd/pkg-config`,
## and adds `unrar` only when its `enableUnfree` argument is set (off by
## default; unRAR's licence is not free). This recipe takes the same
## features less `bzip3` and `zstd/pkg-config` (above). Spack has no ouch
## package.
##
## * `unrar` (config, default off): mirrors `enableUnfree`, and adds the
##   `unrar` feature, which compiles unRAR's C++ sources.
## * `bzip3` is not enabled. Its crate, `libbzip3-sys`, always generates its
##   bindings with bindgen in its build script, which needs libclang at build
##   time (nixpkgs adds `bindgenHook` for it), and this catalog has no
##   libclang recipe. `.bz3` files are handled by the catalog's `bzip3`
##   command meanwhile.
## * Upstream's defaults are `unrar`, `use_zlib`, `use_zstd_thin` and `bzip3`;
##   the recipe always starts from no default features, as nixpkgs does, so
##   that each of the above is an explicit choice.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OuchVersion* = "0.8.3"
  OuchCrateUrl* =
    "https://static.crates.io/crates/ouch/ouch-" & OuchVersion & ".crate"
  OuchCrateSha256* =
    "a661a79bfb976c67761f3c87337b70868dbf01aa58e6894e85038103ea032757"
  OuchSourceRepository* = "https://github.com/ouch-org/ouch"
  OuchFeatures* = @["use_zlib", "use_zstd_thin"]
  OuchUnrarKey* = "package.ouchSource.unrar"
  OuchUnrarDefault* = false

proc ouchFeatures*(unrar = OuchUnrarDefault): seq[string] =
  result = OuchFeatures
  if unrar:
    result.add("unrar")

package ouchSource:
  versions:
    "0.8.3":
      sourceRevision = OuchVersion
      sourceUrl = OuchCrateUrl
      sourceRepository = OuchSourceRepository

  fetch:
    url: OuchCrateUrl
    sha256: OuchCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    ## 0.8.3 sets `rust-version = "1.93.0"`.
    "cargo >=1.93"
    "rustc >=1.93"
    ## The linker rustc drives, the C compiler of zstd-sys's zstd, and the
    ## C++ compiler of the `unrar` option.
    "gcc >=11"

  config:
    ## Add RAR extraction through unRAR's C++ sources, whose licence is not
    ## free (nixpkgs' `enableUnfree`).
    unrar: bool = false

  executable ouch:
    discard

  build:
    setCurrentOwningPackageOverride("ouchSource")
    try:
      let unrar = readConfigurable[bool](OuchUnrarKey, OuchUnrarDefault)
      let pkg = cargo_package(
        features = ouchFeatures(unrar),
        noDefaultFeatures = true)
      discard pkg.executable("ouch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
