## `gping` from source: ping, with a graph.
##
## gping plots the round-trip time of one or more hosts (or the run time of
## commands) as a live terminal chart. It complements the catalog's `mtr` and
## `nmap`: those measure a path or a host once, gping shows how latency moves.
##
## ## What the version pins
##
## 1.21.0, upstream's newest release (tag `gping-v1.21.0`). The source is the
## crate crates.io publishes, not the GitHub tag archive: the crate carries
## its own `Cargo.lock`, which is what `--locked --offline` needs. Its
## SHA-256 is the checksum crates.io publishes for it in the registry index;
## the bytes downloaded on 2026-12-10 hash to the same value.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins the 168 registry crates of
## the crate's `Cargo.lock`, generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. No crate in it
## compiles C on Linux (`cc` is reached only through a Haiku-only
## dependency), so the C toolchain below is the linker driver rustc needs and
## nothing else. The newest `rust-version` in the closure is 1.88.
##
## ## The release profile
##
## Upstream's `lto = true` and `codegen-units = 1` live in its workspace's
## `Cargo.toml`, which the published crate does not include. The recipe sets
## the same two values through cargo's environment, so this build is
## optimized as upstream's release binaries are. Nixpkgs builds from the git
## workspace and gets them the same way.
##
## ## At run time
##
## gping runs `ping` from `PATH` (through the `pinger` crate) and accepts
## only iputils' `ping`: it rejects GNU inetutils'. The recipe does not
## declare that as a runtime dependency yet: the catalog's `iputils` is a
## source recipe with no interface, so a declared dependency on it cannot be
## resolved and would stop every build of this package. A system that runs
## gping provides iputils' `ping`; raw-socket permission for it belongs to
## the system's configuration, not to this package. `--tcp` and `--cmd` do
## not use `ping` at all.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/gp/gping/package.nix`) builds 1.21.0 with no
## features or extra inputs and installs `gping.1`; it exposes no options.
## Spack has no gping package. The crate defines no Cargo features, so the
## recipe has no configuration either. The man page is not installed here:
## the crate does not ship `gping.1`, and generating it means running the
## built binary (`GENERATE_MANPAGE=<path> gping`).
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (rustc and cargo 1.97, gcc 15.2), and the
## result answered `gping --version` with `gping 1.21.0`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GpingVersion* = "1.21.0"
  GpingCrateUrl* =
    "https://static.crates.io/crates/gping/gping-" & GpingVersion & ".crate"
  GpingCrateSha256* =
    "3a071a9e80395b23b514e19dd87cbbc0d37d1a5468ab35ee789fed6f5853ca59"
  GpingReleaseProfileEnv* = @[
    # Upstream's workspace `[profile.release]`, which the crate drops.
    ("CARGO_PROFILE_RELEASE_LTO", "true"),
    ("CARGO_PROFILE_RELEASE_CODEGEN_UNITS", "1"),
  ]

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
    # rustc links the executable through `cc` from PATH; no crate in the
    # closure compiles C on Linux.
    "gcc >=11"
    # A `.crate` is a gzipped tarball: the fetch and the vendor step run
    # `tar`, which executes `gzip`.
    "tar"
    "gzip"

  config:
    discard

  executable gping:
    discard

  build:
    setCurrentOwningPackageOverride("gpingSource")
    try:
      let pkg = cargo_package(extraEnv = GpingReleaseProfileEnv)
      discard pkg.executable("gping")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # iputils' `ping` is needed at run time; see the header for why it is
    # not declared here.
    discard
