## Amp built from its crates.io release.
##
## Amp is a modal terminal text editor inspired by Vim, written in Rust,
## with fuzzy file and symbol search and syntax highlighting.
##
## ## Source and digest
##
## Release 0.7.1, the `.crate` upstream published to crates.io (its
## `.cargo_vcs_info.json` names commit dae913c9, the `0.7.1` tag). Its
## SHA-256 is the checksum crates.io publishes for that file; the file
## downloaded on 2026-12-10 hashes to it. The `.crate` carries upstream's
## `Cargo.lock`.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every registry crate of
## that `Cargo.lock`, generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## ## C code in the closure
##
## Three `-sys` crates compile bundled C with the `cc` crate, so the recipe
## declares a C compiler and no C library:
##
## * `onig_sys` 69.8.1 builds its bundled Oniguruma 6.9.8 (syntect's regex
##   engine). That snapshot uses old-style `()` function-pointer
##   declarations, which are errors under GCC 15's default `-std=gnu23`
##   (kkos/oniguruma#312); `CFLAGS=-std=gnu17` compiles it as before. Nixpkgs
##   instead links the system Oniguruma (`RUSTONIG_SYSTEM_LIBONIG=1`); the
##   bundled copy keeps the editor free of a runtime library the catalog does
##   not carry.
## * `libgit2-sys` 0.16.1 (git2 with default features off: no OpenSSL, no
##   SSH) probes pkg-config for a system libgit2 1.7 and otherwise builds its
##   bundled 1.7.1. The recipe declares no pkg-config, so the probe cannot
##   pick up whatever libgit2 the build host has.
## * `libz-sys` builds its bundled zlib, forced by `LIBZ_SYS_STATIC=1` for
##   the same reason.
##
## Upstream's `build.rs` stamps the "Build revision" Amp shows in normal
## mode from `git rev-parse --short HEAD`, and panics when git is missing,
## unless `BUILD_REVISION` is set; the recipe sets it to the tag's short
## commit. Nixpkgs puts a fake `git` on PATH for the same reason.
##
## Prior art: Nixpkgs (`pkgs/by-name/am/amp`) builds the same release with
## the system Oniguruma and the vendored libgit2; Spack's `amp` is an
## unrelated package. Amp has no Cargo features and neither exposes build
## options, so this recipe has none.
##
## Built in the cloud sandbox (V2) on 2026-12-10: `repro build
## --tool-provisioning=path`, rustc/cargo 1.97 and GCC 15.2. The executable
## links only libc, libm and libgcc_s (the three C libraries are bundled),
## carries `Build revision dae913c`, and a scripted insert-and-save under
## `script(1)` wrote the edited file. Amp has no `--version` flag.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AmpVersion* = "0.7.1"
  AmpSourceUrl* =
    "https://static.crates.io/crates/amp/amp-" & AmpVersion & ".crate"
  AmpSourceHash* =
    "1437507625c7835618d641dc8af0bcd7c922517a19f03b1ef5269cbb77b17a0c"
  AmpSourceRepository* = "https://github.com/jmacdonald/amp"
  AmpBuildRevision* = "dae913c"
    ## The short commit id of tag 0.7.1.
  AmpEnv* = @[
    ("CFLAGS", "-std=gnu17"),
    ("LIBZ_SYS_STATIC", "1"),
    ("BUILD_REVISION", AmpBuildRevision),
  ]
  AmpNativeBuildDeps* = [
    "cargo >=1.70",
    "rustc >=1.70",
    "gcc >=11",
    "tar",
    "gzip",
  ]

package ampSource:
  versions:
    "0.7.1":
      sourceRevision = AmpVersion
      sourceUrl = AmpSourceUrl
      sourceRepository = AmpSourceRepository

  fetch:
    url: AmpSourceUrl
    sha256: AmpSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The locked closure's newest `rust-version` (clap's) is 1.70.
    "cargo >=1.70"
    "rustc >=1.70"
    ## The C compiler of the bundled Oniguruma, libgit2 and zlib, and the
    ## linker driver rustc calls as `cc`.
    "gcc >=11"
    ## The vendor step unpacks the `.crate` gzip tarballs.
    "tar"
    "gzip"

  config:
    discard

  executable amp:
    discard

  build:
    setCurrentOwningPackageOverride("ampSource")
    try:
      let pkg = cargo_package(extraEnv = AmpEnv)
      discard pkg.executable("amp")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
