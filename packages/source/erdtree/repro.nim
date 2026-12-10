## erdtree (`erd`) from source: a file-tree view that prints each entry's
## disk usage beside it, honours `.gitignore`, and colours by file type.
##
## The crate is `erdtree` and the command is `erd`; the package this recipe
## realizes is `erdtree` (`packages/interfaces/erdtree`).
##
## Source: the crates.io `.crate` of 3.1.2, the latest stable release (tag
## `v3.1.2`). Its SHA-256 is the checksum the crates.io index publishes for
## that crate, and it matches the bytes downloaded from static.crates.io
## (2026-12-10).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64 with cargo and rustc 1.97.0 (204 s). Run on a generated
## tree, `erd --disk-usage logical` reported every file's and directory's
## size exactly; in that mode a directory adds no bytes of its own.
##
## ## The closure
##
## 137 crates, every one from crates.io, generated from the crate's own
## `Cargo.lock` by `tools/cargo_vendor_manifest.nim`. On Linux it is pure
## Rust: `cc` is locked only for `cxx` and `link-cplusplus` under
## `iana-time-zone-haiku` and for `errno-dragonfly`, which build on Haiku
## and DragonFly BSD only. The executable is still linked by a C compiler
## driver, which is why `gcc` is declared. Refreshing the closure on a
## version bump:
##
##     nim c --out:/tmp/cargo_vendor_manifest tools/cargo_vendor_manifest.nim
##     /tmp/cargo_vendor_manifest <extracted crate>/Cargo.lock \
##       packages/source/erdtree/cargo-vendor.manifest
##
## ## Known bug
##
## 3.1.2 writes its output with `println!`, which panics when the pipe
## closes early (`erd | head`). Upstream fixed it after the release and has
## published no release since; the recipe builds the release as published.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/er/erdtree/package.nix` (nixos-unstable f13cc226)
## builds the same release from the GitHub tag with `buildRustPackage`: no
## build inputs, features, patches or override arguments, and no
## completions or man page installed. Upstream has no cargo features and
## Spack has no erdtree package, so the recipe offers no configurables.
## `erd --completions <shell>` prints the shell completions.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ErdtreeVersion* = "3.1.2"
  ErdtreeCrateUrl* =
    "https://static.crates.io/crates/erdtree/erdtree-" & ErdtreeVersion &
    ".crate"
  ErdtreeCrateSha256* =
    "6c021f3b970087809e7947b6c936dd5878d8006d427d90d298801b94455f6ab8"
  ErdtreeSourceRepository* = "https://github.com/solidiquis/erdtree.git"
  ErdtreeNativeBuildDeps* = [
    "cargo >=1.92",
    "rustc >=1.92",
    "gcc >=11",
  ]

package erdtreeSource:
  versions:
    "3.1.2":
      sourceRevision = "v" & ErdtreeVersion
      sourceUrl = ErdtreeCrateUrl
      sourceRepository = ErdtreeSourceRepository

  fetch:
    url: ErdtreeCrateUrl
    sha256: ErdtreeCrateSha256
    # A `.crate` wraps its tree in one `erdtree-3.1.2/` directory.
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

  executable erd:
    ## Prints the tree under a directory with each entry's size.
    discard

  build:
    setCurrentOwningPackageOverride("erdtreeSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("erd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
