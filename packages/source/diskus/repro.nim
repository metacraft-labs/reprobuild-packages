## diskus from source: a minimal, fast alternative to `du -sh` that walks a
## directory tree in parallel and prints the total size.
##
## The crate, the command and the package (`packages/interfaces/diskus`)
## are all `diskus`.
##
## Source: the crates.io `.crate` of 0.9.0, the latest stable release (tag
## `v0.9.0`). Its SHA-256 is the checksum the crates.io index publishes for
## that crate, and it matches the bytes downloaded from static.crates.io
## (2026-12-10).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64 with cargo and rustc 1.97.0 (151 s). Run on a generated
## tree, `diskus --apparent-size` reported the files' total exactly and the
## default mode reported the allocated size, each directory's own block
## included. Output is plain bytes when stdout is not a terminal.
##
## ## The closure
##
## 55 crates, every one from crates.io, generated from the crate's own
## `Cargo.lock` by `tools/cargo_vendor_manifest.nim`. The closure is pure
## Rust; the executable is still linked by a C compiler driver, which is why
## `gcc` is declared. Upstream's release profile sets `lto = true` and
## `codegen-units = 1`, and `cargo build --release` honours both. Refreshing
## the closure on a version bump:
##
##     nim c --out:/tmp/cargo_vendor_manifest tools/cargo_vendor_manifest.nim
##     /tmp/cargo_vendor_manifest <extracted crate>/Cargo.lock \
##       packages/source/diskus/cargo-vendor.manifest
##
## ## Features
##
## The crate's one feature, `cli` (on by default), is what builds the
## command: without it the crate is a library only, so the recipe keeps the
## default feature set and offers no configurable.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/di/diskus/package.nix` (nixos-unstable f13cc226)
## builds the same release from the GitHub tag with `buildRustPackage` and
## its default features: no build inputs, patches or override arguments,
## and no man page installed. Spack has no diskus package. The catalog's
## cargo constructor installs the binary alone, so `doc/diskus.1`, which
## the crate ships, is not installed here either.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DiskusVersion* = "0.9.0"
  DiskusCrateUrl* =
    "https://static.crates.io/crates/diskus/diskus-" & DiskusVersion &
    ".crate"
  DiskusCrateSha256* =
    "ec07379c016f78e7ddcd953663b9ed17928ff384928d34d824ed7e463bd3d908"
  DiskusSourceRepository* = "https://github.com/sharkdp/diskus.git"
  DiskusNativeBuildDeps* = [
    "cargo >=1.92",
    "rustc >=1.92",
    "gcc >=11",
  ]

package diskusSource:
  versions:
    "0.9.0":
      sourceRevision = "v" & DiskusVersion
      sourceUrl = DiskusCrateUrl
      sourceRepository = DiskusSourceRepository

  fetch:
    url: DiskusCrateUrl
    sha256: DiskusCrateSha256
    # A `.crate` wraps its tree in one `diskus-0.9.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # `cargo` is what the `from-source-cargo` convention recognises;
    # `rustc` is what it drives.
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable diskus:
    ## Prints the total size of the given paths (the working directory by
    ## default).
    discard

  build:
    setCurrentOwningPackageOverride("diskusSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("diskus")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
