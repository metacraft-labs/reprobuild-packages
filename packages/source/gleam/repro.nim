## `gleam` built from the upstream v1.19.2 release source.
##
## The from-source realization of the `gleam` interface
## (`packages/interfaces/gleam`): the Gleam compiler, build tool, formatter
## and language server, one Rust binary. It runs Gleam's Erlang target with
## the `erlang` package (and `rebar3` for projects with rebar3
## dependencies); neither is needed to build it, so neither is declared.
##
## ## Source and digest
##
## The v1.19.2 tag (commit `ed41eace2dd89054eb2d744c33925261d1eff32e`,
## 2026-10-12), fetched by commit and packed with `git archive`. The SHA-256
## below is of that archive, computed from a clone made on 2026-12-10 with
## the same `git archive --format=tar HEAD` the fetch runs; upstream publishes
## digests for its binaries only. The tree it holds hashes to the source hash
## nixpkgs pins for the tag (`sha256-L7M1/nGDiB4D+yX1cjQ7mqNQ7YuC1BctLXEvnNjPz7A=`).
## The crates.io `gleam` crate is an unrelated project, so the source cannot
## come from there.
##
## `cargo-vendor.manifest` pins the 495 crates.io crates of the tag's
## `Cargo.lock` (no git dependencies). Refresh it with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>` from the new tag.
##
## Not built: the sandbox had Rust 1.97, older than the floor below. The
## first try compiled the dependency closure and stopped in `gleam-core` on
## `Option::map_or_default`. The smoke run is `gleam --version`.
##
## ## Build
##
## `cargo build -p gleam` and `cargo install --path gleam-bin`, the binary
## crate upstream's own `make install` installs (the compiler itself is the
## `gleam-cli` library in `compiler-cli`). TLS for package downloads is
## rustls with the `aws-lc-rs` provider: `aws-lc-sys` and `ring` compile their
## C with the declared `gcc` through the `cc` crate. `aws-lc-sys` 0.44 ships
## pregenerated bindings for Linux x86_64 and aarch64, so neither cmake,
## bindgen nor Perl is needed, and no OpenSSL is linked.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gl/gleam/package.nix` (1.19.2). It links a system
## `aws-lc` (`buildInputs`) where this recipe builds the vendored copy, since
## the catalog has no aws-lc package; the result is the same library,
## statically linked. nixpkgs also applies two patches that move the `zip`
## crate from 8.6.0 to 9.x for CVE-2026-115905..115909; they change
## `Cargo.lock`, and with it the vendored closure, and are not applied here:
## this recipe builds upstream's release as tagged, as upstream's own binaries
## are. Spack has no gleam package. Neither exposes build options; Gleam's
## crates have no features to choose.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GleamVersion* = "1.19.2"
  GleamCommit* = "ed41eace2dd89054eb2d744c33925261d1eff32e"
  GleamGitUrl* = "https://github.com/gleam-lang/gleam.git"
  GleamArchiveSha256* =
    "1ecb839ae597b96627a4b3ecf2c71beaa3639f337307e0ee0298697211754338"
  GleamCrateCount* = 495
    ## Crates.io entries in the tag's `Cargo.lock`; its other 17 packages
    ## are workspace members.
  GleamSmokeCommand* = "gleam --version"
    ## The V2 smoke run: prints `gleam 1.19.2`.

package gleamSource:
  versions:
    "1.19.2":
      sourceRevision = "v" & GleamVersion
      sourceUrl = GleamGitUrl
      sourceRepository = GleamGitUrl

  fetch:
    gitUrl: GleamGitUrl
    gitRevision: GleamCommit
    sha256: GleamArchiveSha256
    # `git archive` writes no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `compiler-core` calls `Option::map_or_default`, stable since Rust
    # 1.98.0; upstream CI builds with the current stable toolchain.
    "cargo >=1.98"
    "rustc >=1.98"
    # rustc links through `cc`, and `ring` and `aws-lc-sys` compile C.
    "gcc >=11"
    # The git fetch, and the `.crate` gzip tarballs of the vendor step.
    "git"
    "tar"
    "gzip"

  config:
    discard

  executable gleam:
    discard

  build:
    setCurrentOwningPackageOverride("gleamSource")
    try:
      let pkg = cargo_package(package = "gleam", installPath = "gleam-bin")
      discard pkg.executable("gleam")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
