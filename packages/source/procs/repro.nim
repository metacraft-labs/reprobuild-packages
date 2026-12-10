## `procs` from source.
##
## procs, a `ps` replacement with colored, searchable and tree output
## (dalance/procs). The crate, the command and the package are all
## `procs`.
##
## ## What the version pins
##
## 0.14.12, upstream's newest tag and its newest crates.io release. The
## digest below is the checksum crates.io publishes for
## `procs-0.14.12.crate`, and the downloaded bytes matched it.
##
## ## What the closure needs
##
## 301 crates.io crates. On Linux they are pure Rust: `bindgen` and `cc`
## are in the lockfile only for the macOS `libproc` binding, and no Linux
## build script compiles C. The executable is still linked through a C
## compiler driver (rustc's default linker on gnu and darwin targets). The
## crate's `rust-version` is 1.88.
##
## ## The one option
##
## `docker` (default on, as upstream's `default = ["docker"]` and as
## Nixpkgs builds it) adds the Docker column, which asks the local Docker
## daemon's socket which container each process belongs to. Turning it off
## builds with `--no-default-features` and drops `dockworker` and `tokio`
## from the compiled graph; the vendored closure stays the same, because
## the lockfile does.
##
## Prior art: Nixpkgs `pkgs/by-name/pr/procs/package.nix` (0.14.12, default
## features; `bindgenHook` and `libiconv` on Darwin only). Spack has no
## `procs` package. This recipe publishes the command only, not the man
## page or completions Nixpkgs generates by running it.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (cargo and rustc 1.97.0, gcc 15.2) took 433 s;
## the built command reported `procs 0.14.12`, and `procs 1` listed PID 1.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ProcsVersion* = "0.14.12"
  ProcsCrateUrl* =
    "https://static.crates.io/crates/procs/procs-" & ProcsVersion & ".crate"
  ProcsCrateSha256* =
    "e2d1297d59b20d9bd1c6d9f98c682f8e779097465d6a2055482d73d8f4d17260"
  ProcsDockerKey* = "package.procsSource.docker"
    ## The configurable that turns the Docker column on or off.

proc procsCargoFeatures*(docker: bool):
    tuple[features: seq[string], noDefaultFeatures: bool] =
  ## The Cargo feature selection for the `docker` option. Upstream's only
  ## default feature is `docker`, so turning it off is
  ## `--no-default-features` with nothing added back.
  if docker:
    (features: newSeq[string](), noDefaultFeatures: false)
  else:
    (features: newSeq[string](), noDefaultFeatures: true)

package procsSource:
  versions:
    "0.14.12":
      sourceRevision = "v" & ProcsVersion
      sourceUrl = ProcsCrateUrl
      sourceRepository = "https://github.com/dalance/procs.git"

  fetch:
    url: ProcsCrateUrl
    sha256: ProcsCrateSha256
    # A `.crate` is a gzipped tar whose single top-level directory is
    # `<name>-<version>`.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain (the crate needs rustc 1.88).
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # rustc links a native executable through `cc` from PATH on gnu and
      # darwin targets, and an action's PATH holds only what the recipe
      # declares. On the msvc target the linker comes from the MSVC
      # environment the dev environment activates.
      "gcc >=11"

  config:
    ## The Docker column (upstream's default `docker` feature).
    docker: bool = true

  executable procs:
    discard

  build:
    setCurrentOwningPackageOverride("procsSource")
    try:
      let selection = procsCargoFeatures(readConfigurable[bool](ProcsDockerKey))
      let pkg = cargo_package(features = selection.features,
                              noDefaultFeatures = selection.noDefaultFeatures)
      discard pkg.executable("procs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
