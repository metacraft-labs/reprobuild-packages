## `ast-grep` from source: structural code search, lint and rewrite.
##
## ast-grep (https://github.com/ast-grep/ast-grep) matches patterns written
## as code against Tree-sitter syntax trees, for the 28 languages whose
## grammars it bundles. This recipe realizes the `ast-grep` interface in
## `packages/interfaces/ast-grep`.
##
## ## What the version pins
##
## 0.51.3, upstream's newest release and the version the interface's archive
## arm fetches, as the crates.io `.crate` of the CLI crate `ast-grep` (the
## tree the lockfile's checksums are computed against; its workspace
## siblings `ast-grep-core`, `-config`, `-language`, ... are published crates
## and arrive through the vendored closure). Its SHA-256 is the checksum
## crates.io publishes for it in the registry index (`cksum`), and the bytes
## downloaded on 2026-12-10 match it. 0.51.3 declares
## `rust-version = "1.90.0"`, which the catalog's Rust toolchain satisfies.
##
## Build status: built in the cloud sandbox (V2): a path-mode build
## (`--tool-provisioning=path`, Rust 1.97.0) on x86_64 Linux, then
## `ast-grep --version` and `sg run -p 'console.log($A)'` (and `$$$A`) over a
## JavaScript fixture, with `ast-grep` on `PATH` for the `sg` launcher.
##
## ## Two commands
##
## The crate has two binary targets, `ast-grep` and `sg`, and `cargo install`
## (which `cargo_package` runs) installs both, as upstream's own release
## archive and `cargo install ast-grep` do. `sg` is upstream's deprecated
## short alias: on Linux it prints a deprecation warning and runs `ast-grep`
## from `PATH`, so it works only beside it.
##
## Nixpkgs (`pkgs/by-name/as/ast-grep`) builds `--bin ast-grep` alone and
## adds `sg` only with `enableLegacySg = true`, because `sg` is also the name
## of shadow-utils' group command. That option is not mirrored:
## `cargo_package` has no way to install a subset of a crate's binaries, so
## the installed tree always holds both. A profile that also carries
## shadow-utils has two `sg` commands; which one wins is the profile's
## `PATH` order.
##
## ## The C it compiles, against Spack
##
## The `tree-sitter` runtime crate and each of the 28 grammar crates
## (`tree-sitter-bash` ... `tree-sitter-zig`) compile C through the `cc`
## crate, so `gcc` is declared, as Spack's `ast-grep` declares a C compiler
## for the same reason; rustc also links through `cc`. Spack builds
## `crates/cli` of the GitHub tree with `--locked`, the same crate this
## `.crate` is. Nixpkgs deletes the repository's `.cargo/config.toml` (an
## aarch64 cross-linker setting) before building; the `.crate` carries no
## `.cargo/` directory, so there is nothing to remove. Neither exposes a
## feature option; upstream defines no cargo features.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `.crate`'s `Cargo.lock` (258), generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/ast-grep/cargo-vendor.manifest

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AstGrepVersion* = "0.51.3"
  AstGrepCrateUrl* =
    "https://static.crates.io/crates/ast-grep/ast-grep-" & AstGrepVersion &
    ".crate"
  AstGrepCrateSha256* =
    "78e0e8ed63caaaa9223f2a5fd01c8280c85650968ff359cf6a003868498e916b"

package astGrepSource:
  versions:
    "0.51.3":
      sourceRevision = AstGrepVersion
      sourceUrl = AstGrepCrateUrl
      sourceRepository = "https://github.com/ast-grep/ast-grep.git"

  fetch:
    url: "https://static.crates.io/crates/ast-grep/ast-grep-0.51.3.crate"
    sha256: "78e0e8ed63caaaa9223f2a5fd01c8280c85650968ff359cf6a003868498e916b"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # The bundled Tree-sitter grammars compile C through the `cc` crate, and
    # rustc links through `cc`.
    "gcc >=11"

  config:
    discard

  executable `ast-grep`:
    ## The command, `ast-grep`.
    discard

  executable sg:
    ## Upstream's deprecated alias, a launcher that runs `ast-grep`.
    discard

  build:
    setCurrentOwningPackageOverride("astGrepSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("ast-grep")
      discard pkg.executable("sg")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The grammars are compiled in; nothing is loaded at run time unless a
    # project configures a custom language library of its own.
    discard
