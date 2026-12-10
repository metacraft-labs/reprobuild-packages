## `mask` from source: a task runner whose tasks are a Markdown file.
##
## mask (https://github.com/jacobdeichert/mask) reads a `maskfile.md`: each
## heading is a command, its fenced code block the script that runs, in any
## language whose interpreter is on `PATH`. This recipe realizes the `mask`
## interface in `packages/interfaces/mask`.
##
## ## What the version pins
##
## 0.11.7, upstream's newest release and the version the interface's archive
## arm fetches, as the crates.io `.crate` (the tree the lockfile's checksums
## are computed against). Its SHA-256 is the checksum crates.io publishes for
## it in the registry index (`cksum`), and the bytes downloaded on 2026-12-10
## match it.
##
## Build status: built in the cloud sandbox (V2): a path-mode build
## (`--tool-provisioning=path`, Rust 1.97.0) on x86_64 Linux, then
## `mask --version` and one task run from a `maskfile.md`.
##
## ## Against Nixpkgs and Spack
##
## Upstream defines no cargo features. Nixpkgs (`pkgs/by-name/ma/mask`)
## builds the crate with its defaults and exposes no option (the
## interpreters it lists are for its test suite only); Spack has no mask
## package. So this recipe has no option either.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `.crate`'s `Cargo.lock` (94; 27 of them are built on Linux), generated
## with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/mask/cargo-vendor.manifest
##
## The closure is Rust only; `gcc` is declared because rustc links the
## executable through `cc` from `PATH`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MaskVersion* = "0.11.7"
  MaskCrateUrl* =
    "https://static.crates.io/crates/mask/mask-" & MaskVersion & ".crate"
  MaskCrateSha256* =
    "ba85a8c0064e7da6c928afcf44810d38ccf70d2e509770876a3bf7846fa8d8fc"

package maskSource:
  versions:
    "0.11.7":
      sourceRevision = MaskVersion
      sourceUrl = MaskCrateUrl
      sourceRepository = "https://github.com/jacobdeichert/mask.git"

  fetch:
    url: "https://static.crates.io/crates/mask/mask-0.11.7.crate"
    sha256: "ba85a8c0064e7da6c928afcf44810d38ccf70d2e509770876a3bf7846fa8d8fc"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable mask:
    discard

  build:
    setCurrentOwningPackageOverride("maskSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("mask")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # A maskfile's scripts run under whichever interpreter their code block
    # names (sh, bash, python, node, ...), found on the user's PATH at run
    # time; mask itself links nothing beyond libc.
    discard
