## bupstash built from its crates.io release.
##
## bupstash is an encrypted, deduplicating backup tool: it splits files or
## command output into content-defined chunks and stores them, encrypted on
## the client, in a local repository or one reached over ssh; its keys can be
## split so that a machine can add backups without being able to read them.
## The recipe builds the one `bupstash` command.
##
## ## What the version pins
##
## 0.12.0 (2022-11-07), upstream's latest tagged release (`master` carries an
## unreleased 0.12.1). The source is the crate upstream published to
## crates.io, whose files match the signed `v0.12.0` tag. Its SHA-256 is the
## checksum the crates.io index publishes for it, and it matches the bytes
## downloaded here. `cargo-vendor.manifest` pins the 104 crates of the
## crate's `Cargo.lock`, each by the checksum the lock records. Built in the
## cloud sandbox (V2): a path-mode `repro` build against the libsodium recipe,
## whose `bupstash` reports `bupstash-0.12.0` and backs up and restores a
## test tree.
##
## ## What it links
##
## bupstash links the system libsodium: its `build.rs` asks pkg-config for
## `libsodium` and stops without it (the bindings are pre-generated, so
## nothing runs bindgen). The catalog's libsodium is a build dependency, and
## the recipe points pkg-config at its install tree. SQLite, zstd and lz4 are
## compiled from the C sources bundled in their `*-sys` crates -- bupstash
## turns on rusqlite's `bundled` feature itself and checks at startup that
## the SQLite it links is the one its checksum VFS was written for -- and
## blake3 assembles its x86-64 kernels; all of that goes through the `cc`
## crate and the C compiler.
##
## ## Prior art
##
## nixpkgs (pkgs/by-name/bu/bupstash) builds the same release with
## pkg-config and libsodium, default features and no patches, and renders
## the man pages from their ronn sources. The catalog has no ronn, so this
## recipe installs no man pages. There are no feature switches to mirror in
## `config:`: nixpkgs has none, and the crate's one optional feature,
## `simd-rollsum`, needs a nightly compiler. Spack has no bupstash package.

import std/os

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  BupstashVersion* = "0.12.0"
  BupstashCrateUrl* =
    "https://static.crates.io/crates/bupstash/bupstash-" & BupstashVersion &
      ".crate"
  BupstashCrateSha256* =
    "8a5148692e22d78de28a6e8d2969d80e6d943e61c210b6cc76f7a36a4dff0bf4"
  BupstashSourceRepository* = "https://github.com/andrewchambers/bupstash"
  LibsodiumRecipe* = "libsodium"
  BupstashNativeBuildDeps* = [
    "cargo >=1.92",
    "rustc >=1.92",
    "gcc >=11",
    "pkg-config",
    "tar",
    "gzip",
  ]
  BupstashBuildDeps* = [
    "libsodium >=1.0.14",
  ]
  BupstashRuntimeDeps* = [
    "libsodium >=1.0.14",
  ]

func bupstashEnv*(libsodiumInstallRoot: string): seq[(string, string)] =
  ## Where `build.rs`'s pkg-config finds libsodium. Its `libsodium.pc` says
  ## `prefix=/usr`, so the sysroot maps the `-L/usr/lib` it reports onto the
  ## install tree.
  @[
    ("PKG_CONFIG_PATH",
      libsodiumInstallRoot / "usr" / "lib" / "pkgconfig"),
    ("PKG_CONFIG_SYSROOT_DIR", libsodiumInstallRoot),
  ]

package bupstashSource:
  versions:
    "0.12.0":
      sourceRevision = "v" & BupstashVersion
      sourceUrl = BupstashCrateUrl
      sourceRepository = BupstashSourceRepository

  fetch:
    url: BupstashCrateUrl
    sha256: BupstashCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # The `cc` crate compiles SQLite, zstd, lz4, blake3's assembly and
    # bupstash's own checksum VFS with it.
    "gcc >=11"
    # `build.rs` finds libsodium with it.
    "pkg-config"
    # The vendor step unpacks the `.crate` gzip tarballs.
    "tar"
    "gzip"

  buildDeps:
    # `sodium_bin2base64` and `sodium_base642bin` arrived in 1.0.14. It must
    # be a full build: the `crypto_box_curve25519xchacha20poly1305_*`
    # functions bupstash calls are left out of `--enable-minimal`.
    "libsodium >=1.0.14"

  config:
    discard

  executable bupstash:
    discard

  build:
    setCurrentOwningPackageOverride("bupstashSource")
    try:
      let libsodium = sourcePackageInstallRoot(LibsodiumRecipe)
      let pkg = cargo_package(extraEnv = bupstashEnv(libsodium))
      discard pkg.executable("bupstash")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Linked dynamically.
    "libsodium >=1.0.14"
