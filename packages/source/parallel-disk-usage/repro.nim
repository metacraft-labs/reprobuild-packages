## parallel-disk-usage (`pdu`) from source: walks a directory tree in
## parallel and draws its disk usage as a sorted chart of bars, one row per
## entry, down to a chosen depth.
##
## The crate is `parallel-disk-usage` and the command is `pdu`; the package
## this recipe realizes is `parallel-disk-usage`
## (`packages/interfaces/parallel-disk-usage`).
##
## Source: the crates.io `.crate` of 0.24.1, the latest stable release (tag
## `0.24.1`). Its SHA-256 is the checksum the crates.io index publishes for
## that crate, and it matches the bytes downloaded from static.crates.io
## (2026-12-10).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64 with cargo and rustc 1.97.0 (227 s). Run on a generated
## tree, `pdu --quantity=apparent-size --bytes-format=plain` reported every
## directory's size exactly, each directory's own entry included.
##
## ## The closure
##
## 113 crates, every one from crates.io, generated from the crate's own
## `Cargo.lock` by `tools/cargo_vendor_manifest.nim`. The closure is pure
## Rust; the executable is still linked by a C compiler driver, which is why
## `gcc` is declared. The crate declares no `rust-version`, but the locked
## `sysinfo` 0.40.3 needs Rust 1.95, so the toolchain floor here is 1.95
## rather than the catalog's usual 1.92. Refreshing the closure on a
## version bump:
##
##     nim c --out:/tmp/cargo_vendor_manifest tools/cargo_vendor_manifest.nim
##     /tmp/cargo_vendor_manifest <extracted crate>/Cargo.lock \
##       packages/source/parallel-disk-usage/cargo-vendor.manifest
##
## ## Features
##
## `cli` (on by default) builds the `pdu` command and pulls in `json`, the
## `--json-input`/`--json-output` support. The command cannot be built
## without either, so the recipe keeps the default feature set and offers
## no configurable.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/pa/parallel-disk-usage/package.nix` (nixos-unstable
## f13cc226) builds the same release from the GitHub tag with
## `buildRustPackage` and its default features, skips the one test that
## mounts a squashfs image through FUSE (`cross_device_excludes_mount`),
## and installs the man page and the bash, fish and zsh completions from the
## repository's `exports/`. It offers no override arguments, and Spack has
## no parallel-disk-usage package. The crate does not ship `exports/` and
## the catalog's cargo constructor installs the binary alone, so neither the
## man page nor the completions are installed here.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PduVersion* = "0.24.1"
  PduCrateUrl* =
    "https://static.crates.io/crates/parallel-disk-usage/" &
    "parallel-disk-usage-" & PduVersion & ".crate"
  PduCrateSha256* =
    "7e9ab2cc4cef187fb3e44ed1cc1b60a3265e36f7cb7155a86185872407b177e4"
  PduSourceRepository* =
    "https://github.com/KSXGitHub/parallel-disk-usage.git"
  PduNativeBuildDeps* = [
    "cargo >=1.95",
    "rustc >=1.95",
    "gcc >=11",
  ]

package parallelDiskUsageSource:
  versions:
    "0.24.1":
      sourceRevision = PduVersion
      sourceUrl = PduCrateUrl
      sourceRepository = PduSourceRepository

  fetch:
    url: PduCrateUrl
    sha256: PduCrateSha256
    # A `.crate` wraps its tree in one `parallel-disk-usage-0.24.1/`
    # directory.
    extractStrip: 1

  nativeBuildDeps:
    # `cargo` is what the `from-source-cargo` convention recognises;
    # `rustc` is what it drives. 1.95: the locked `sysinfo` 0.40.3 needs it.
    "cargo >=1.95"
    "rustc >=1.95"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable pdu:
    ## Draws the disk-usage chart of the given paths.
    discard

  build:
    setCurrentOwningPackageOverride("parallelDiskUsageSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("pdu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
