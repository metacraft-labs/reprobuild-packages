## `procs` from source.
##
## procs is a modern replacement for `ps` (dalance/procs). This recipe
## realizes the `procs` interface (`packages/interfaces/procs`) by building
## the same release that interface's archive provides.
##
## ## What the version pins
##
## 0.14.12, upstream's newest release, fetched as the crate crates.io
## publishes (it declares `rust-version = "1.88"`). The SHA-256 is the
## checksum the crates.io registry index records for `procs 0.14.12`; the
## downloaded crate matched it.
##
## ## The `docker` variant
##
## Upstream's one cargo feature, `docker`, on by default, adds a column
## naming the Docker container a process runs in (through the
## `dockworker` client and `tokio`). The `docker` variant mirrors it with
## the same default; turning it off builds with `--no-default-features`.
## Either way the closure is pure Rust on Linux: `bindgen` is in the
## lockfile for the macOS-only `libproc` and FreeBSD-only `bsd-kvm-sys`
## crates and is not built here, so no libclang is needed and the only C
## tool is the linker driver.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## crate's `Cargo.lock` (301), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. Upstream's `build.rs` writes completions and a man
## page only when `COMPLETION_PATH` or `MAN_PATH` is set; the recipe sets
## neither.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/pr/procs/package.nix` builds the default features
## and generates completions and the man page by running the built binary;
## its other inputs are macOS-only. This recipe installs the command only.
## Spack has no procs package.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/procs --tool-provisioning=path` with the engine of
## reprobuild 0.2.38, rustc and cargo 1.99 and gcc 16.2 from nixpkgs on PATH,
## default configuration. The built command's `--version` answered `procs
## 0.14.12`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ProcsVersion* = "0.14.12"
  ProcsCrateUrl* =
    "https://static.crates.io/crates/procs/procs-" & ProcsVersion & ".crate"
  ProcsCrateSha256* =
    "e2d1297d59b20d9bd1c6d9f98c682f8e779097465d6a2055482d73d8f4d17260"

package procsSource:
  versions:
    "0.14.12":
      sourceRevision = "v" & ProcsVersion
      sourceUrl = ProcsCrateUrl
      sourceRepository = "https://github.com/dalance/procs.git"

  fetch:
    url: ProcsCrateUrl
    sha256: ProcsCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares. The closure itself compiles no C on Linux.
    "gcc >=11"

  config:
    ## Build upstream's default `docker` feature: a column naming the Docker
    ## container each process runs in.
    docker: variant bool = true

  executable procs:
    discard

  build:
    setCurrentOwningPackageOverride("procsSource")
    try:
      # `docker` is upstream's only default feature, so leaving the
      # defaults out is exactly "without docker".
      let pkg = cargo_package(noDefaultFeatures = not docker.value)
      discard pkg.executable("procs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
