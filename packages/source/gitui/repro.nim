## gitui from source: a fast terminal user interface for git.
##
## Version 0.28.1, the latest stable release. The source is the crates.io
## `.crate`, the tree the lockfile's own checksums are computed against.
## Its SHA-256 is the `cksum` crates.io publishes for gitui 0.28.1 in its
## index, and it matched the bytes downloaded on 2026-12-10.
##
## Build status: not built. Its cargo step was replayed by hand on 2026-12-10
## (`cargo build --release --locked` with the environment below, rustc
## 1.97, 172 s on two jobs): the binary reported `gitui 0.28.1` and linked
## the host's OpenSSL 3 and zlib, not a bundled OpenSSL.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins all 417 crates of the
## upstream `Cargo.lock` by URL and SHA-256, generated with
## `tools/cargo_vendor_manifest.nim`. Refresh it on a version bump:
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/gitui/cargo-vendor.manifest
##
## ## Native libraries
##
## The build follows Nixpkgs (`pkgs/by-name/gi/gitui`); Spack has no gitui
## package.
##
## * OpenSSL is the catalog's, from the sibling `openssl` recipe, with
##   `OPENSSL_NO_VENDOR=1` as Nixpkgs sets it: upstream's default
##   `vendor-openssl` feature would otherwise compile a second, bundled
##   OpenSSL into the binary. The variables that point `openssl-sys` at it
##   are the ones the `vaultwarden` recipe uses.
## * zlib is the catalog's, found through pkg-config.
## * libgit2 and libssh2 are compiled from the sources `libgit2-sys` and
##   `libssh2-sys` bundle: the catalog carries neither library. Nixpkgs links
##   the system libgit2.
## * Nixpkgs also lists cmake, but nothing in this lockfile runs it, so this
##   recipe does not.
##
## ## The version stamp
##
## Upstream's `build.rs` runs `git rev-parse HEAD` unless
## `BUILD_GIT_COMMIT_ID` is set, and reads the clock unless
## `SOURCE_DATE_EPOCH` is. Nixpkgs deletes `build.rs` instead. This recipe
## keeps it and sets both from the release commit the `.crate` records in
## `.cargo_vcs_info.json`, with `GITUI_RELEASE=1`, so `gitui --version`
## prints `gitui 0.28.1` and no build reads an enclosing repository or the
## time it ran.
##
## Neither Nixpkgs nor Spack exposes a configuration switch for gitui, so
## this recipe declares none; upstream's cargo features keep their defaults.

import repro_project_dsl
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/adapters/cross_zig
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  GituiVersion* = "0.28.1"
  GituiCrateUrl* = "https://static.crates.io/crates/gitui/gitui-" &
    GituiVersion & ".crate"
  GituiCrateSha256* =
    "d954a5965af855ddf318556fd654c9a5a0f7901f21edc52ede4698aa6765e7b9"
  GituiVendoredCrates* = 417
  GituiReleaseCommit* = "e24fb45df1584ee8d8ebdc4258531b4a91ca975d"
    ## `.cargo_vcs_info.json` of the `.crate`; the `v0.28.1` tag.
  GituiReleaseEpoch* = "1774394129"
    ## The commit time of `GituiReleaseCommit` (2026-03-24T23:15:29Z).
  OpensslRecipe = "openssl"

proc gituiEnv*(ct: CrossTarget; opensslPrefix: string):
    seq[(string, string)] =
  ## OpenSSL's location for `openssl-sys`, and the version stamp `build.rs`
  ## would otherwise read from git and the clock.
  result = @[("OPENSSL_NO_VENDOR", "1")]
  let triple = ct.tripleOrEmpty()
  if triple.len > 0:
    let key = cargoTripleEnvKey(triple)
    result.add((key & "_OPENSSL_DIR", opensslPrefix))
    result.add((key & "_OPENSSL_STATIC", "1"))
  else:
    result.add(("OPENSSL_DIR", opensslPrefix))
  result.add(("GITUI_RELEASE", "1"))
  result.add(("BUILD_GIT_COMMIT_ID", GituiReleaseCommit))
  result.add(("SOURCE_DATE_EPOCH", GituiReleaseEpoch))

package gituiSource:
  versions:
    "0.28.1":
      sourceRevision = "v" & GituiVersion
      sourceUrl = GituiCrateUrl
      sourceRepository = "https://github.com/gitui-org/gitui.git"

  fetch:
    url: "https://static.crates.io/crates/gitui/gitui-0.28.1.crate"
    sha256: "d954a5965af855ddf318556fd654c9a5a0f7901f21edc52ede4698aa6765e7b9"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # Upstream's minimum is rustc 1.88; the catalog's toolchain floor is the
    # one its other cargo recipes declare.
    "cargo >=1.92"
    "rustc >=1.92"
    # The `*-sys` crates compile libgit2, libssh2 and oniguruma's C through
    # the `cc` crate, and rustc links through `cc`.
    "gcc >=11"
    # How `libz-sys` finds the catalog's zlib.
    "pkg-config"

  buildDeps:
    "openssl >=3.0"
    "zlib >=1.2"

  config:
    discard

  executable gitui:
    discard

  build:
    setCurrentOwningPackageOverride("gituiSource")
    try:
      let openssl = sourcePackageInstallPath(OpensslRecipe, "usr")
      let pkg = cargo_package(
        extraEnv = gituiEnv(activeCrossTarget(), openssl))
      discard pkg.executable("gitui")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
    "zlib >=1.2"
    "git"
