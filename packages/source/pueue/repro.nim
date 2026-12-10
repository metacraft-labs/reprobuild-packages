## `pueue` from source: a queue for long-running shell commands.
##
## pueue (https://github.com/Nukesor/pueue) is two executables from one
## crate: the `pueued` daemon, which runs the queued commands sequentially
## or in parallel groups, and the `pueue` client, which adds, inspects,
## pauses and reorders them over the daemon's socket. This recipe realizes
## the `pueue` interface in `packages/interfaces/pueue` and installs both.
##
## ## What the version pins
##
## 4.0.5, upstream's newest release, as the crates.io `.crate` (the tree the
## lockfile's checksums are computed against). Its SHA-256 is the checksum
## crates.io publishes for it in the registry index (`cksum`), and the bytes
## downloaded on 2026-12-10 match it. 4.0.5 declares `rust-version = "1.88"`,
## which the catalog's Rust toolchain satisfies.
##
## Build status: built in the cloud sandbox (V2): a path-mode build
## (`--tool-provisioning=path`, Rust 1.97.0) on x86_64 Linux, then a round
## trip through the daemon: `pueued -d`, `pueue add`, `pueue status` (the
## task succeeded), `pueue log` (its output) and `pueue shutdown`.
##
## ## Against Nixpkgs and Spack
##
## Upstream defines no cargo features, and neither Nixpkgs
## (`pkgs/by-name/pu/pueue`) nor Spack (`pueue`) exposes an option, so this
## recipe has none. Both build the `pueue` crate with its defaults, as here.
## Spack declares a C compiler for it, for the reason below; Nixpkgs adds
## bindgen only on macOS, where the `libproc` crate generates bindings, and
## no Linux build reaches that crate. Both also write shell completions
## after the install by running the built `pueue`; this recipe installs the
## executables only, like the catalog's other cargo recipes.
##
## ## The dependency closure, and the C it compiles
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `.crate`'s `Cargo.lock` (328), generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/pueue/cargo-vendor.manifest
##
## The client and daemon talk over TLS through rustls, whose crypto provider
## here is `ring`; `ring` compiles C and assembly through the `cc` crate,
## and rustc links through `cc` as well, so `gcc` is declared. No crate in a
## Linux build needs `cmake`, `perl` or libclang.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PueueVersion* = "4.0.5"
  PueueCrateUrl* =
    "https://static.crates.io/crates/pueue/pueue-" & PueueVersion & ".crate"
  PueueCrateSha256* =
    "017bd5b458b8239e69c3026b8a9aae0904b1fb0a6f63c619dfdfeeccbeeb1bfa"

package pueueSource:
  versions:
    "4.0.5":
      sourceRevision = PueueVersion
      sourceUrl = PueueCrateUrl
      sourceRepository = "https://github.com/Nukesor/pueue.git"

  fetch:
    url: "https://static.crates.io/crates/pueue/pueue-4.0.5.crate"
    sha256: "017bd5b458b8239e69c3026b8a9aae0904b1fb0a6f63c619dfdfeeccbeeb1bfa"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `ring` compiles C through the `cc` crate, and rustc links through `cc`.
    "gcc >=11"

  config:
    discard

  executable pueue:
    ## The client: `pueue add`, `pueue status`, `pueue log`, ...
    discard

  executable pueued:
    ## The daemon the client talks to; `pueue` starts none of its own.
    discard

  build:
    setCurrentOwningPackageOverride("pueueSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("pueue")
      discard pkg.executable("pueued")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The daemon runs each task through the user's shell (`sh -c`); it links
    # nothing beyond libc.
    discard
