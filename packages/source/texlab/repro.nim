## `texlab` from source.
##
## TexLab, the LaTeX language server, built from its Cargo workspace. It
## serves the LaTeX buffers of the editors in this catalog (neovim, helix,
## zed).
##
## ## What the version pins
##
## 5.26.0, the latest upstream release, the same version the
## `packages/interfaces/texlab` release archive carries. crates.io stopped
## at 4.3.2 (2022), so the source is the upstream repository at the commit
## the `v5.26.0` tag names, taken as `git archive` of that commit (the
## `gitUrl` fetch). The SHA-256 is over that archive, computed from bytes
## produced here (2026-12-10) by the same clone-and-archive steps the fetch
## runs, twice, with the same result; upstream publishes no source
## checksum.
##
## ## What the closure needs
##
## 239 crates, vendored from `cargo-vendor.manifest` beside this file
## (`tools/cargo_vendor_manifest.nim` over the workspace `Cargo.lock`), all
## from crates.io. One of them, `alloca`, compiles a small C file through
## the `cc` crate, so `gcc` is both that compiler and the driver rustc
## links through. The workspace's `rust-version` is 1.89, inside the
## catalog's rustc range. `package` / `installPath` select the one binary
## crate, `crates/texlab`.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/te/texlab/package.nix`) builds the same tag with
## `buildRustPackage` and the default features, which is what this recipe
## does. It also generates a man page with `help2man`; this recipe does not,
## because the catalog has no `help2man` and the page only restates
## `--help`. Spack has no TexLab package. Neither exposes a feature option.
##
## ## Verification
##
## Not built with `repro` (no V2 run): the engine at this catalog's pin
## could not complete a build in the sandbox it was tried in. Built by hand
## instead (2026-12-10):
## a cargo `--release --locked -p texlab` build of this archive
## (rustc 1.97.0, 1m44s on 4 vCPU with 2 jobs) produced `texlab` reporting
## `texlab 5.26.0`, which answered an LSP `initialize` over stdio.
## The contract test beside this file checks the pins, not a build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TexlabVersion* = "5.26.0"
  TexlabRepository* = "https://github.com/latex-lsp/texlab.git"
  TexlabCommit* = "45c3ced6790b508a12a2aab1938e58023173017e"
  TexlabArchiveSha256* =
    "4392604ba7cc20a23901d7d7b8920136d91a069c89604eb3273afcb3f07d2165"

package texlabSource:
  versions:
    "5.26.0":
      sourceRevision = "v" & TexlabVersion
      sourceUrl = TexlabRepository
      sourceRepository = TexlabRepository

  fetch:
    gitUrl: TexlabRepository
    gitRevision: TexlabCommit
    sha256: TexlabArchiveSha256
    # `git archive` has no top-level directory: the workspace root lands at
    # `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares.
    "gcc >=11"

  config:
    discard

  executable texlab:
    discard

  build:
    setCurrentOwningPackageOverride("texlabSource")
    try:
      let pkg = cargo_package(
        package = "texlab",
        installPath = "crates/texlab")
      discard pkg.executable("texlab")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
