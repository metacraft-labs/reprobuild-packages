## `trippy` from source: the `trip` traceroute and ping TUI.
##
## Trippy combines traceroute and ping in one terminal UI: per-hop loss,
## latency and jitter, with ICMP, UDP and TCP probes. The package is `trippy`;
## the command it publishes is `trip`.
##
## ## What the version pins
##
## 0.13.0, upstream's newest release (tag `0.13.0`). The source is the
## `trippy` crate crates.io publishes, which holds the `trip` binary (the
## TUI itself is the `trippy-tui` library crate it depends on) and its own
## `Cargo.lock`. Its SHA-256 is the checksum crates.io publishes for it in
## the registry index; the bytes downloaded on 2026-12-10 hash to the same
## value.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins the 269 registry crates of
## that `Cargo.lock`, generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. None compiles C on
## Linux: the only `cc` user is a Haiku-only dependency, and there is no TLS
## stack. The C toolchain below is rustc's linker driver.
##
## ## Features
##
## The crate's default feature `tui` is what makes the `trip` binary exist
## (`required-features = ["tui"]`), so the recipe builds the defaults. The
## other features (`core`, `dns`, `packet`, `privilege`) only re-export the
## library crates for use as a dependency. Nixpkgs
## (`pkgs/by-name/tr/trippy/package.nix`) builds the same default set and
## exposes no options; Spack has no trippy package. So the recipe has no
## configuration.
##
## ## At run time
##
## On Linux `trip` needs raw sockets: root, or `CAP_NET_RAW` in its permitted
## set (it raises the capability, opens its sockets and drops all of them).
## Granting that is the operating system module's job, not this package's.
## `--unprivileged` mode exists only on macOS in this release.
##
## Shell completions and a man page come from the built binary
## (`trip --generate <shell>`, `trip --generate-man`); they are not installed
## here, because producing them means running the target binary at build
## time.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (rustc and cargo 1.97, gcc 15.2), and the
## result answered `trip --version` with `trip 0.13.0`.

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
    # rustc links the executable through `cc` from PATH; no crate in the
    # closure compiles C on Linux.
    "gcc >=11"
    # A `.crate` is a gzipped tarball: the fetch and the vendor step run
    # `tar`, which executes `gzip`.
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
