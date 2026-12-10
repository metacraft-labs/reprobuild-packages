## `rmpc` from source: a terminal client for the Music Player Daemon.
##
## rmpc (Rusty Music Player Client) browses and controls an MPD server and
## shows album art through the kitty, iTerm or sixel graphics protocols. The
## package this recipe realizes is `rmpc`, `packages/interfaces/rmpc`;
## crates.io publishes the crate under the same name.
##
## ## What the version pins
##
## 0.12.0, the newest release (upstream tag `v0.12.0`), the same version the
## interface's release archive carries. It declares `rust-version = "1.97.1"`
## (as do `rmpc-mpd` and `rmpc-shared`, its two companion crates), so the
## toolchain range below admits only the catalog's Rust 1.97.1 release, not
## 1.94. nixpkgs still carries 0.11.0.
##
## Digest: `RmpcCrateSha256` is the `cksum` the crates.io index publishes
## for `rmpc` 0.12.0, and equals the SHA-256 of the crate downloaded on
## 2026-12-10. Every entry of `cargo-vendor.manifest` was compared with the
## index's `cksum` for that crate version the same day.
##
## Built in the cloud sandbox (V2): `repro build packages/source/rmpc
## --tool-provisioning=path --daemon=off` on Linux x86_64, with rustc 1.99.1
## and cargo 1.99.0 from nixpkgs and gcc 15.2 from PATH, and the installed
## `rmpc --version` printed `rmpc 0.12.0 git v0.12.0`.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` pins all 389 crates of the `Cargo.lock` the crate
## ships, generated with
## `nim r tools/cargo_vendor_manifest.nim <crate>/Cargo.lock`. No crate links
## a C library. `psm` (through `stacker`) compiles a small C and assembly
## file with the `cc` crate, so the C compiler below is used for more than
## the link. nixpkgs also lists `pkg-config` and `cmake`; nothing in this
## closure runs either, so they are not declared.
##
## ## The version stamp
##
## `build.rs` stamps `git describe --match 'v*'` into the binary through
## `vergen-gitcl`, and `rmpc --version` prints it after the crate version.
## The crate carries no `.git`, and the directory above the build is this
## catalog's own checkout, so the stamp would otherwise describe this
## repository. The recipe sets `VERGEN_GIT_DESCRIBE`, which vergen emits in
## place of running git, to the upstream tag, the value upstream's own
## release build prints. nixpkgs sets the same variable.
##
## `build.rs` also writes the man page and the bash, fish and zsh
## completions into the parent of the crate directory (it assumes the crate
## sits in upstream's workspace), which here is `target/` in this recipe
## directory, beside `src/`: outside `.repro/` and not ignored by git, so
## delete it after a local build. They are not installed; nixpkgs installs
## them, and doing so here needs a `files` collection.
##
## ## Options
##
## Neither nixpkgs (`pkgs/by-name/rm/rmpc/package.nix`) nor Spack exposes a
## switch, and the crate defines no Cargo feature, so there is none here.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RmpcVersion* = "0.12.0"
  RmpcCrateUrl* =
    "https://static.crates.io/crates/rmpc/rmpc-" & RmpcVersion & ".crate"
  RmpcCrateSha256* =
    "e25129a412ad37771f9ff0bc9cba0616d3f0c559816edfda828e43f926fdfbb6"

proc rmpcEnv*(): seq[(string, string)] =
  ## The version stamp, fixed to the upstream tag instead of whatever git
  ## repository encloses the build.
  @[("VERGEN_GIT_DESCRIBE", "v" & RmpcVersion)]

package rmpcSource:
  versions:
    "0.12.0":
      sourceRevision = "v" & RmpcVersion
      sourceUrl = RmpcCrateUrl
      sourceRepository = "https://github.com/mierak/rmpc.git"

  fetch:
    url: RmpcCrateUrl
    sha256: RmpcCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # `rust-version = "1.97.1"` in the crate's Cargo.toml.
    "cargo >=1.97.1"
    "rustc >=1.97.1"
    # rustc links through `cc` from PATH (decision 35), and `psm` compiles
    # C and assembly through the `cc` crate.
    "gcc >=11"

  config:
    discard

  executable rmpc:
    discard

  build:
    setCurrentOwningPackageOverride("rmpcSource")
    try:
      let pkg = cargo_package(extraEnv = rmpcEnv())
      discard pkg.executable("rmpc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
