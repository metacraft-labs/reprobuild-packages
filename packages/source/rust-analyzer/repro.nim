## `rust-analyzer` from source.
##
## The Rust language server, built from its Cargo workspace. It realizes
## the `rust-analyzer` package reprobuild's standard library declares
## (`repro_dsl_stdlib/packages/rust_analyzer.nim`), which today has only a
## Nix realization; this recipe does not redefine it.
##
## ## What the version pins
##
## Release `2026-08-24`, NOT the newest tag. Every release from
## `2026-08-31` on (through `2026-12-07`, the newest on 2026-12-10) sets the
## workspace `rust-version` to 1.98, and the newest rustc this catalog
## realizes is 1.97.1. `2026-08-24` is the last release whose
## `rust-version` (1.95) the catalog's rustc satisfies. Move the pin when
## the catalog's rustc reaches 1.98.
##
## Upstream publishes no source archive or source checksum, so the source
## is the repository at the commit the tag names, taken as `git archive` of
## that commit (the `gitUrl` fetch). The SHA-256 is over that archive,
## computed from bytes produced here (2026-12-10) by the same
## clone-and-archive steps the fetch runs, twice, with the same result.
##
## ## What the closure needs
##
## 333 crates, vendored from `cargo-vendor.manifest` beside this file
## (`tools/cargo_vendor_manifest.nim` over the workspace `Cargo.lock`), all
## from crates.io. The only crates that compile C (`libmimalloc-sys`,
## `tikv-jemalloc-sys`) sit behind the optional allocator features, so the
## default build compiles none; `gcc` is declared because rustc links
## through `cc`. `package` / `installPath` select the server crate,
## `crates/rust-analyzer`.
##
## `CFG_RELEASE` is the version string `rust-analyzer --version` prints;
## upstream's `xtask dist` and Nixpkgs both set it, and without it the
## build script falls back to `0.0.0`.
##
## ## Prior art and options
##
## Nixpkgs (`pkgs/by-name/ru/rust-analyzer-unwrapped/package.nix`) builds
## the same workspace with `buildRustPackage`, sets `CFG_RELEASE`, and
## offers `useMimalloc ? false`, which turns on the crate's `mimalloc`
## feature. `-d:rustAnalyzerMimalloc` is the same option here, with the same
## default (off). Nixpkgs also builds `rust-analyzer-proc-macro-srv`; this
## recipe publishes only the server, the one command the package
## declares, as upstream's `cargo xtask install --server` does. Nixpkgs'
## wrapper that defaults `RUST_SRC_PATH` is not reproduced: without it
## rust-analyzer asks `rustc --print sysroot` for the standard library's
## source, which a toolchain with its `rust-src` component answers. Spack has no
## rust-analyzer package of its own; its `rust` package installs the one in
## the Rust distribution under the `+dev` variant.
##
## ## Verification
##
## Not built with `repro` (no V2 run): the engine at this catalog's pin
## could not complete a build in the sandbox it was tried in. Built by hand
## instead (2026-12-10):
## a cargo `--release --locked -p rust-analyzer` build of this
## archive with `CFG_RELEASE` set (rustc 1.97.0, 6m08s on 4 vCPU with 2
## jobs) produced `rust-analyzer` reporting `rust-analyzer 2026-08-24`, which
## answered an LSP `initialize` over stdio.
## The contract test beside this file checks the pins, not a build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RustAnalyzerVersion* = "2026-08-24"
  RustAnalyzerRepository* = "https://github.com/rust-lang/rust-analyzer.git"
  RustAnalyzerCommit* = "5c156cdfb047ea171ba255dcdcd86236d98a389e"
  RustAnalyzerArchiveSha256* =
    "7292589407290f05dfe6d0b90e8073c861449bcee072780c41b18e8dee6afd77"
  ## The workspace's `rust-version` at this release.
  RustAnalyzerMinimumRustc* = "1.95"
  rustAnalyzerMimalloc* {.booldefine.} = false

proc rustAnalyzerFeatures*(): seq[string] =
  ## The cargo features this build enables on top of the defaults.
  if rustAnalyzerMimalloc:
    result.add("mimalloc")

package rustAnalyzerSource:
  versions:
    "2026-08-24":
      sourceRevision = RustAnalyzerVersion
      sourceUrl = RustAnalyzerRepository
      sourceRepository = RustAnalyzerRepository

  fetch:
    gitUrl: RustAnalyzerRepository
    gitRevision: RustAnalyzerCommit
    sha256: RustAnalyzerArchiveSha256
    # `git archive` has no top-level directory: the workspace root lands at
    # `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    "cargo >=1.95"
    "rustc >=1.95"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares. `mimalloc` also compiles C through it.
    "gcc >=11"

  config:
    discard

  executable `rust-analyzer`:
    discard

  build:
    setCurrentOwningPackageOverride("rustAnalyzerSource")
    try:
      let pkg = cargo_package(
        features = rustAnalyzerFeatures(),
        extraEnv = @[("CFG_RELEASE", RustAnalyzerVersion)],
        package = "rust-analyzer",
        installPath = "crates/rust-analyzer")
      discard pkg.executable("rust-analyzer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
