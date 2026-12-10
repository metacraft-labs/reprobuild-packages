## `tree-sitter` from source: the Tree-sitter command-line tool.
##
## The crate is `tree-sitter-cli` and the command is `tree-sitter`; the
## package this recipe realizes is `tree-sitter`, the interface reprobuild's
## standard library declares in `repro_dsl_stdlib/packages/tree_sitter.nim`
## (with its Nix realization, which stays as it is). The crate name appears
## only in the fetch URL, because that is the name crates.io publishes under.
## The C library is a separate package, `tree-sitter-runtime`.
##
## ## What the version pins
##
## 0.27.2, upstream's newest release, as the crates.io `.crate` (the tree the
## lockfile's checksums are computed against). Its SHA-256 is the checksum
## crates.io publishes for it in the registry index (`cksum`), and the bytes
## downloaded on 2026-12-10 match it. 0.27.2 declares
## `rust-version = "1.90"`, which the catalog's Rust toolchain satisfies. The
## Windows archives in `packages/contributions/tree-sitter*` are upstream's
## 0.27.0.
##
## Build status: not built. A path-mode build (`--tool-provisioning=path`)
## stops at tool resolution: the `libclang` identity has only a Nix
## realization, and path mode realizes a library only through an
## `environmentPrefix` arm, which it does not have yet.
##
## ## Features, against Nixpkgs and Spack
##
## * `qjs-rt` -- the embedded QuickJS runtime behind
##   `tree-sitter generate --js-runtime native`, which evaluates a
##   `grammar.js` without Node -- is upstream's default feature and what its
##   release binaries, Nixpkgs (`pkgs/by-name/tr/tree-sitter`) and Spack
##   (`tree-sitter +cli`) build. It is the `config:` value `withQuickJs`,
##   on by default. Without it `generate` needs `node` for a `grammar.js`,
##   which is the command's default runtime in either build.
## * `wasm` (loading grammars compiled to WebAssembly, through wasmtime) is
##   not built, as Nixpkgs' `wasmSupport` is off by default. It is not
##   offered.
## * The web playground is not embedded. Upstream's build script embeds it
##   only when the repository's docs and web binding sit beside the crate,
##   which a `.crate` never has; `tree-sitter playground` then serves those
##   files from a checkout named by `TREE_SITTER_DIR`. Nixpkgs patches the
##   command out instead when its `webUISupport` is off.
##
## ## What the build needs
##
## With `qjs-rt`, `rquickjs-sys` compiles QuickJS through the `cc` crate and
## its build script runs bindgen over QuickJS's header, which loads
## libclang: hence `libclang` (Nixpkgs adds `rustPlatform.bindgenHook`,
## Spack `llvm +clang`). `gcc` compiles the C and is the `cc` rustc links
## through. The build script records the git commit only when the crate's
## parent directory is a git checkout, which the extracted `.crate` is not,
## so the version line does not depend on where the build ran.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `.crate`'s `Cargo.lock` (278, wasmtime's included, as the lockfile lists
## them), generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/tree-sitter/cargo-vendor.manifest

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TreeSitterVersion* = "0.27.2"
  TreeSitterCrateUrl* =
    "https://static.crates.io/crates/tree-sitter-cli/tree-sitter-cli-" &
    TreeSitterVersion & ".crate"
  TreeSitterCrateSha256* =
    "d81cd9b073d90002025fe3d36b21cf5fd4240b333d18455db916af7bee5687a0"
  TreeSitterWithQuickJsKey* = "package.treeSitterSource.withQuickJs"
    ## The `config:` value that keeps upstream's default `qjs-rt` feature.

proc treeSitterNoDefaultFeatures*(withQuickJs: bool): bool =
  ## `qjs-rt` is upstream's only default feature, so dropping it is
  ## `--no-default-features`; `wasm` is never requested.
  not withQuickJs

package treeSitterSource:
  versions:
    "0.27.2":
      sourceRevision = TreeSitterVersion
      sourceUrl = TreeSitterCrateUrl
      sourceRepository = "https://github.com/tree-sitter/tree-sitter.git"

  fetch:
    url: "https://static.crates.io/crates/tree-sitter-cli/tree-sitter-cli-0.27.2.crate"
    sha256: "d81cd9b073d90002025fe3d36b21cf5fd4240b333d18455db916af7bee5687a0"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # QuickJS and the Tree-sitter runtime compile C through the `cc` crate,
    # and rustc links through `cc`.
    "gcc >=11"
    # bindgen, run by `rquickjs-sys`'s build script, loads libclang.
    "libclang"

  config:
    ## Upstream's default `qjs-rt` cargo feature: the embedded QuickJS
    ## runtime for `tree-sitter generate --js-runtime native`. On, as
    ## upstream's release binaries, Nixpkgs and Spack build it.
    withQuickJs: bool = true

  executable `tree-sitter`:
    ## The command, `tree-sitter`.
    discard

  build:
    setCurrentOwningPackageOverride("treeSitterSource")
    try:
      let pkg = cargo_package(noDefaultFeatures = treeSitterNoDefaultFeatures(
        readConfigurable[bool](TreeSitterWithQuickJsKey, true)))
      discard pkg.executable("tree-sitter")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `tree-sitter generate` runs `node` for a `grammar.js` unless
    # `--js-runtime native` is given, and `tree-sitter build` runs a C
    # compiler; both come from the user's PATH, as the interface's `node`
    # sub-tool says. The executable links nothing beyond libc.
    discard
