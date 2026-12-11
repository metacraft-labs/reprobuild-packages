## `trippy` from source: a traceroute and ping TUI (`trip`).
##
## Upstream is `fujiapple852/trippy` (Apache-2.0). The crate on crates.io is
## `trippy`, the command it installs is `trip`; the package this recipe
## realizes is `packages/interfaces/trippy`.
##
## ## What the version and the digest pin
##
## 0.13.0, the latest stable release (tag `0.13.0`) and the version nixpkgs
## carries. The `.crate` SHA-256 below is the checksum crates.io's index
## publishes for `trippy 0.13.0`; the downloaded crate was hashed and matched
## it (2026-12-10).
##
## ## What the closure needs
##
## 269 crates, vendored from the manifest beside this file, which
## `tools/cargo_vendor_manifest.nim` generated from the `Cargo.lock` inside
## the crate. The workspace members `trippy-core`, `trippy-tui` and the rest
## are separate crates.io crates and arrive through that closure. On
## x86_64-linux-gnu nothing in the normal or build graph compiles C, so the
## only C tool is the driver rustc links the executable through.
##
## ## Features
##
## The crate's default feature is `tui`, and the `trip` binary requires it
## (`required-features = ["tui"]`), so the build keeps the defaults. The
## other features (`core`, `dns`, `packet`, `privilege`) only re-export
## library crates and change nothing about the command.
##
## ## What it needs at run time
##
## `trip` sends ICMP, UDP and TCP probes through raw sockets, so it needs
## `CAP_NET_RAW` (or root) when it runs. Its `-u`/`--unprivileged` mode is
## macOS-only in 0.13, so it does not avoid this on Linux. Granting that
## capability belongs to the system that installs it, not to this build.
##
## ## Nixpkgs prior art
##
## `pkgs/by-name/tr/trippy/package.nix` builds the same release from the
## GitHub tree with `cargoBuildFlags = [ "--package=trippy" ]`, which is the
## crate this recipe builds directly, and generates shell completions after
## the install. It exposes no override options and Spack has no package, so
## there is no option to mirror.
##
## Built in the cloud sandbox (V2): `repro build packages/source/trippy` with
## `--tool-provisioning=path`, then `trip --version` (2026-12-10). Path
## mode only; Nix- and tarball-mode builds were not run.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TrippyVersion* = "0.13.0"
  TrippyCrateUrl* =
    "https://static.crates.io/crates/trippy/trippy-" & TrippyVersion & ".crate"
  TrippyCrateSha256* =
    "d3086a737a738e1518ccb22be3c86577dca03fd433f78214f219cff1f3ce957a"

package trippySource:
  versions:
    "0.13.0":
      sourceRevision = TrippyVersion
      sourceUrl = TrippyCrateUrl
      sourceRepository = "https://github.com/fujiapple852/trippy.git"

  fetch:
    url: TrippyCrateUrl
    sha256: TrippyCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"
    # The vendor step unpacks each `.crate` (gzip tarballs; tar execs gzip).
    "tar"
    "gzip"

  config:
    discard

  executable trip:
    discard

  build:
    setCurrentOwningPackageOverride("trippySource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("trip")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
