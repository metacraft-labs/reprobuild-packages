## dutree from source: a command-line disk-usage analyser that prints a
## coloured tree of a directory, with each entry's size and share of its
## parent, and can aggregate or exclude entries.
##
## The crate, the command and the package (`packages/interfaces/dutree`) are
## all `dutree`. The program builds on Linux, macOS and FreeBSD only: its
## size and colour code is gated on those three `target_os` values.
##
## Source: the crates.io `.crate` of 0.2.18, the latest release (tag
## `v0.2.18`, which is also upstream's newest commit). The crate rather than
## the tag's tree: the tree's `test/` fixtures carry non-ASCII names and
## dangling symlinks, which the crate excludes. Its SHA-256 is the
## checksum the crates.io index publishes for that crate, and it matches the
## bytes downloaded from static.crates.io (2026-12-10).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64 with cargo and rustc 1.97.0 (142 s), from the crate's
## lockfile as published. Run on a generated tree, `dutree --bytes`
## reported every directory's size exactly, each directory's own entry
## included.
##
## ## The closure
##
## 17 crates, every one from crates.io, generated from the crate's own
## `Cargo.lock` by `tools/cargo_vendor_manifest.nim`. The closure is pure
## Rust; the executable is still linked by a C compiler driver, which is why
## `gcc` is declared.
##
## That lockfile is in cargo's version 2 format: checksums on each package,
## as in version 3, but no `version` marker, so the generator refuses it as
## a version 1 file. For a lockfile with only crates.io sources the two
## formats carry the same data, so the manifest was generated from a copy
## with `version = 3` added and nothing else changed. The build itself uses
## the crate's lockfile as published. Refreshing the closure on a version
## bump:
##
##     nim c --out:/tmp/cargo_vendor_manifest tools/cargo_vendor_manifest.nim
##     { sed -n 1,2p Cargo.lock; printf 'version = 3\n\n'
##       sed -n '3,$p' Cargo.lock; } > /tmp/Cargo.v3.lock
##     /tmp/cargo_vendor_manifest /tmp/Cargo.v3.lock \
##       packages/source/dutree/cargo-vendor.manifest
##
## The lockfile dates from 2021 and pins three crates with RustSec
## advisories: arc-swap 0.4.7 (RUSTSEC-2020-0091), regex 1.3.9
## (RUSTSEC-2022-0013, a denial of service when compiling an untrusted
## pattern; dutree compiles only the user's own `-x` argument) and
## thread_local 1.0.1 (RUSTSEC-2022-0006). Upstream never merged the
## dependency updates, and the recipe builds the lockfile as published, as
## nixpkgs does.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/du/dutree/package.nix` (nixos-unstable f13cc226)
## builds the same release from the GitHub tag (dropping `test/`) with
## `buildRustPackage` and upstream's lockfile unchanged: no build inputs,
## features, patches or override arguments, and no completions or man page,
## which upstream does not have. Upstream has no cargo features and Spack
## has no dutree package, so the recipe offers no configurables.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DutreeVersion* = "0.2.18"
  DutreeCrateUrl* =
    "https://static.crates.io/crates/dutree/dutree-" & DutreeVersion &
    ".crate"
  DutreeCrateSha256* =
    "1d55fc4eb114ad99f46b3b989aad4d809f8f7e31dc34a69b95a33a148f802198"
  DutreeSourceRepository* = "https://github.com/nachoparker/dutree.git"
  DutreeNativeBuildDeps* = [
    "cargo >=1.92",
    "rustc >=1.92",
    "gcc >=11",
  ]

package dutreeSource:
  versions:
    "0.2.18":
      sourceRevision = "v" & DutreeVersion
      sourceUrl = DutreeCrateUrl
      sourceRepository = DutreeSourceRepository

  fetch:
    url: DutreeCrateUrl
    sha256: DutreeCrateSha256
    # A `.crate` wraps its tree in one `dutree-0.2.18/` directory.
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

  executable dutree:
    ## Prints the coloured size tree of the given paths.
    discard

  build:
    setCurrentOwningPackageOverride("dutreeSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("dutree")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
