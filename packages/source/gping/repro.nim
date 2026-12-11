## `gping` from source: ping, with a latency graph in the terminal.
##
## Upstream is `orf/gping` (MIT). The crate on crates.io and the command are
## both `gping`; the package this recipe realizes is
## `packages/interfaces/gping`.
##
## ## What the version and the digest pin
##
## 1.21.0, the latest stable release (tag `gping-v1.21.0`) and the version
## nixpkgs carries. The `.crate` SHA-256 below is the checksum crates.io's
## index publishes for `gping 1.21.0`; the downloaded crate was hashed and
## matched it (2026-12-10).
##
## ## What the closure needs
##
## 168 crates, vendored from the manifest beside this file, which
## `tools/cargo_vendor_manifest.nim` generated from the `Cargo.lock` inside
## the crate. Every crate's digest is the one that lockfile records. On
## x86_64-linux-gnu no crate in the normal or build dependency graph has a
## build script that compiles C, so the only C tool is the driver rustc
## links the executable through.
##
## ## What it runs
##
## gping does not open raw sockets itself: its `pinger` crate spawns the
## host's `ping` and parses its output, so the `ping` from iputils has to be
## on `PATH` when it runs. That is a run-time requirement of the command,
## not something the build needs. It is not declared in `runtimeDeps:` yet:
## the catalog's `iputils` is a source recipe with no interface, and a
## `runtimeDeps:` entry naming it fails tool resolution in a path-mode build
## (`--tool-provisioning=path` finds no `iputils` executable on `PATH`).
## Declare it once `iputils` has an interface.
##
## ## Nixpkgs prior art
##
## `pkgs/by-name/gp/gping/package.nix` builds the same release with
## `rustPlatform.buildRustPackage` and no feature flags, puts `iputils` in
## its `nativeCheckInputs` on Linux only (for its tests), and installs
## `gping.1` from the GitHub tree. The crate does not ship `gping.1`, so
## this recipe publishes only the command.
## Nixpkgs exposes no override options for it and Spack has no package, so
## there is no option to mirror.
##
## Built in the cloud sandbox (V2): `repro build packages/source/gping` with
## `--tool-provisioning=path`, then `gping --version` (2026-12-10). Path
## mode only; Nix- and tarball-mode builds were not run.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GpingVersion* = "1.21.0"
  GpingCrateUrl* =
    "https://static.crates.io/crates/gping/gping-" & GpingVersion & ".crate"
  GpingCrateSha256* =
    "3a071a9e80395b23b514e19dd87cbbc0d37d1a5468ab35ee789fed6f5853ca59"

package gpingSource:
  versions:
    "1.21.0":
      sourceRevision = "gping-v" & GpingVersion
      sourceUrl = GpingCrateUrl
      sourceRepository = "https://github.com/orf/gping.git"

  fetch:
    url: GpingCrateUrl
    sha256: GpingCrateSha256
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

  executable gping:
    discard

  build:
    setCurrentOwningPackageOverride("gpingSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("gping")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # gping runs the host's `ping` (iputils); see the header for why it is
    # not declared here yet.
    discard
