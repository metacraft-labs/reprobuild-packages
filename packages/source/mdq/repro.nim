## `mdq` from source: select and filter parts of Markdown documents, like jq
## does for JSON (yshavit/mdq).
##
## Built in the cloud sandbox (V2): a path-mode build produced an `mdq` that
## reports version 0.10.0 and selects list items from a Markdown file.
##
## ## What the version pins
##
## 0.10.0, the latest release (tag `v0.10.0`, 2026-03-22), and the version
## `packages/interfaces/mdq` fetches as release archives: an alternative
## realization of one package, not a second package.
##
## The source is the release's crates.io archive. Its SHA-256 is the
## registry's published checksum (the `cksum` of the crates.io index entry
## for 0.10.0), and it matches the bytes downloaded here. The crate is the
## tag's tree (`.cargo_vcs_info.json` names commit c4eccd0e) with cargo's
## normalized `Cargo.toml`, and it carries the release's `Cargo.lock`, which
## `cargo-vendor.manifest` beside this file is generated from:
##
##     nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock \
##       packages/source/mdq/cargo-vendor.manifest
##
## ## What the closure needs
##
## 72 crates, all from crates.io. None compiles C: the closure has no `cc`,
## `ring`, `openssl-sys` or other `-sys` crate except `windows-sys`, which
## builds only for Windows. The crate's `build.rs` is pure Rust too: it reads
## `tests/md_cases/*.toml` and writes the integration-test table into
## `OUT_DIR`, so the crate's `tests/` directory has to stay in the source
## tree. The C compiler below is only the driver rustc links through.
##
## mdq has no cargo features. nixpkgs (`pkgs/by-name/md/mdq/package.nix`)
## builds the same tag with no extra inputs, flags or patches; Spack has no
## mdq package. So there is no option to mirror.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MdqVersion* = "0.10.0"
  MdqCrateUrl* =
    "https://static.crates.io/crates/mdq/mdq-" & MdqVersion & ".crate"
  MdqCrateSha256* =
    "677a1ef35d6cd33f762610bbcabe7baed2cc9bc540340c66b819438e68b92287"
  MdqSourceRepository* = "https://github.com/yshavit/mdq.git"
  MdqNativeBuildDeps* = [
    "cargo >=1.92",
    "rustc >=1.92",
    "gcc >=11",
  ]

package mdqSource:
  versions:
    "0.10.0":
      sourceRevision = "v" & MdqVersion
      sourceUrl = MdqCrateUrl
      sourceRepository = MdqSourceRepository

  fetch:
    url: MdqCrateUrl
    sha256: MdqCrateSha256
    # A crate archive wraps its tree in one `mdq-<version>/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust toolchain. `rust-version` in the crate is 1.85.1; the floor
    # here is the catalog's current one, as for every cargo recipe.
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu, and the pinned nixpkgs' rustc's too), and
    # an action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable mdq:
    discard

  build:
    setCurrentOwningPackageOverride("mdqSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("mdq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
