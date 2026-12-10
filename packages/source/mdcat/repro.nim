## `mdcat` from source: Markdown rendered in the terminal.
##
## Not built.
##
## ## What the version pins
##
## 2.20.2 (tag `mdcat-2.20.2`), the latest release. The original repository
## (swsnr/mdcat) is archived; development continues at BIRSAx2/mdcat, which
## also publishes the crate. The source is the crate as published on
## crates.io. Its SHA-256 is the `cksum` the crates.io index publishes for
## it, which matches the bytes downloaded here (2026-12-10). The crate
## carries the `Cargo.lock` the build is locked to; it differs from the one
## at the tag, which is why the crate and not the tag archive is pinned.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of that
## `Cargo.lock` (480, all from crates.io), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. The crate declares `rust-version = "1.95"`, hence
## the toolchain floor, and no cargo features.
##
## ## Native libraries
##
## The dependency set is nixpkgs' (`pkgs/by-name/md/mdcat/package.nix`):
## `curl` and `openssl`, found through `pkg-config`, which the recipe
## declares as a capability. `curl-sys` links the declared libcurl rather
## than building its bundled copy, `openssl-sys` requires a system OpenSSL,
## and `libz-sys` links the declared zlib.
##
## Where it departs from nixpkgs:
##
##   * nixpkgs also lists `oniguruma`, but `onig_sys` builds its bundled
##     copy unless `RUSTONIG_SYSTEM_LIBONIG` is set, which nixpkgs does not
##     set either; the recipe does not declare it.
##   * `zlib` is declared, because `libz-sys` links it; nixpkgs gets it
##     through curl's propagated inputs.
##   * nixpkgs renders `mdcat.1` with asciidoctor and installs `mdless` and
##     `mdpick` as symlinks to `mdcat` (`mdpick` wrapped with `fzf`). The
##     recipe publishes `mdcat` alone: the man page would add a Ruby
##     toolchain, and `mdless` is the same program under a second name.
##
## nixpkgs exposes no override arguments, the crate declares no features,
## and Spack has no mdcat package, so there is no option to mirror.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MdcatVersion* = "2.20.2"
  MdcatCrateUrl* = "https://static.crates.io/crates/mdcat/mdcat-" &
    MdcatVersion & ".crate"
  MdcatCrateSha256* =
    "82ef1963494427a7ec5acdc11a98af440a6d3affa13b4ece14296bff1e1804f9"
  MdcatSourceRepository* = "https://github.com/BIRSAx2/mdcat.git"
  MdcatNativeBuildDeps* = ["cargo >=1.95", "rustc >=1.95", "gcc >=11",
                           "pkg-config"]
  MdcatBuildDeps* = ["curl", "openssl >=3.0", "zlib"]

package mdcatSource:
  versions:
    "2.20.2":
      sourceRevision = "mdcat-" & MdcatVersion
      sourceUrl = MdcatCrateUrl
      sourceRepository = MdcatSourceRepository

  fetch:
    url: MdcatCrateUrl
    sha256: MdcatCrateSha256
    # A crate archive wraps its tree in one `mdcat-<version>/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.95"
    "rustc >=1.95"
    # The C compiler `curl-sys`, `onig_sys` and `psm` build with, and the
    # driver rustc links through.
    "gcc >=11"
    # How `curl-sys`, `openssl-sys` and `libz-sys` find their libraries.
    "pkg-config"

  buildDeps:
    "curl"
    "openssl >=3.0"
    "zlib"

  config:
    discard

  executable mdcat:
    discard

  build:
    setCurrentOwningPackageOverride("mdcatSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("mdcat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "curl"
    "openssl >=3.0"
    "zlib"
