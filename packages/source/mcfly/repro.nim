## `mcfly` from source: shell history search with a small neural network.
##
## mcfly replaces the shell's reverse history search (ctrl-r) with a
## full-screen search over a SQLite history database it keeps per user, and
## ranks the matches by the directory, the exit status and the time of each
## command. `mcfly init bash|zsh|fish` prints the shell integration, which is
## compiled into the executable.
##
## ## What the version pins
##
## 0.9.4, the newest release on crates.io (2025-12-24) and the newest
## upstream tag. The source is the crates.io `.crate`. Its SHA-256 is the
## `checksum` crates.io publishes for the version; the bytes downloaded for
## this recipe matched it. The crate carries upstream's `Cargo.lock`, which
## is byte-identical to the one at tag `v0.9.4`.
##
## The crate declares no `rust-version`; its `edition = "2024"` needs rustc
## 1.85 or newer, and the highest `rust-version` in its closure is 1.82, so
## the catalog's 1.94 toolchain builds it.
##
## ## SQLite is compiled in
##
## Cargo's default feature `sqlite-bundled` (`rusqlite/bundled`) compiles
## the SQLite amalgamation that `libsqlite3-sys` 0.36.0 ships into the
## executable through the `cc` crate, so the build needs a C compiler and
## nothing else (the crate's bindings are pregenerated: no bindgen, no
## libclang), and the executable loads no `libsqlite3` at run time. This is
## also what Nixpkgs builds: its `mcfly` lists `sqlite` and `pkg-config` as
## inputs but keeps the default feature on, so the bundled copy is the one
## linked. Spack has no mcfly package. Neither offers a configuration
## option, so this recipe exposes none.
##
## Nixpkgs also patches the shell scripts to call `$out/bin/mcfly` by
## absolute path. That is not mirrored: the scripts read `$MCFLY_PATH`
## first and otherwise find `mcfly` on `PATH`, which is where a profile
## puts it.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## upstream `Cargo.lock` (184, all from crates.io, none from git), generated
## with `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/mcfly --tool-provisioning=path` with rustc/cargo 1.99.1
## and gcc 16.2.0 from nixpkgs on `PATH`; the executable answers
## `mcfly 0.9.4` and `mcfly init zsh` prints the integration. It links only
## glibc and `libgcc_s`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  McflyVersion* = "0.9.4"
  McflyCrateUrl* =
    "https://static.crates.io/crates/mcfly/mcfly-" & McflyVersion & ".crate"
  McflyCrateSha256* =
    "e616125d8210badeebcd7c9319ad014242e75cb144513868a6f735150addeced"
    ## crates.io's published checksum for mcfly 0.9.4.

package mcflySource:
  versions:
    "0.9.4":
      sourceRevision = "v" & McflyVersion
      sourceUrl = McflyCrateUrl
      sourceRepository = "https://github.com/cantino/mcfly.git"

  fetch:
    url: McflyCrateUrl
    sha256: McflyCrateSha256
    # A `.crate` wraps its tree in one `mcfly-0.9.4/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `libsqlite3-sys` compiles the bundled SQLite with `cc`, and rustc
    # links the executable through `cc` from PATH (decision 35).
    "gcc >=11"

  config:
    discard

  executable mcfly:
    discard

  build:
    setCurrentOwningPackageOverride("mcflySource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("mcfly")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
