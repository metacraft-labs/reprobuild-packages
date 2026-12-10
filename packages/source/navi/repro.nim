## `navi` from source: an interactive cheat-sheet runner for the shell.
##
## navi lists commands from cheat sheets, lets the user pick one in a fuzzy
## finder, prompts for its arguments and runs it or hands it to the shell.
## `navi widget bash|zsh|fish` prints the shell integration, which is
## compiled into the executable.
##
## ## What the version pins
##
## 2.24.0, the newest stable release on crates.io (2026-02-22; a
## `v2.25.0-beta1` tag exists and is not a release). The source is the
## crates.io `.crate`. Its SHA-256 is the `checksum` crates.io publishes
## for the version; the bytes downloaded for this recipe matched it. The
## crate carries upstream's `Cargo.lock`, byte-identical to the one at tag
## `v2.24.0`.
##
## The crate ships a `rust-toolchain.toml` naming channel 1.81.0. Only a
## rustup proxy reads it: with the catalog's `rustc` and `cargo`, rust-lang's
## release toolchain, the file is inert. Where the `cargo` on `PATH` is a
## rustup proxy, it selects Rust 1.81.0 instead, downloading it if it is
## not installed. The closure's highest `rust-version` is 1.81.
##
## ## The closure compiles no C
##
## All 132 crates of the lock come from crates.io, none from git, and none
## builds C. The executable is still linked through `cc` (decision 35), so
## `gcc` is declared.
##
## ## The finder is a run-time program
##
## navi runs `fzf` (its default finder) or `sk` (with `--finder skim`) as
## an external program; neither is compiled in. Nixpkgs wraps the
## executable so `fzf` (`withFzf ? true`) and `wget` are on its `PATH`.
## This recipe
## does not declare `fzf` in `runtimeDeps:`: the engine resolves a run-time
## dependency as a tool of the build, and the catalog's `fzf` interface has
## no realization for Linux yet, so declaring it would make navi
## unbuildable wherever `fzf` is not already on `PATH`. `fzf` is a run-time
## need that whatever installs navi must supply; no profile here does yet.
##
## ## Configuration
##
## Upstream has no default features and two opt-out ones. They are exposed
## as configurables, both on by default, so the default build is upstream's
## and Nixpkgs':
##
## * `commandExecution` (off selects `disable-command-execution`): navi
##   prints the chosen command instead of running it.
## * `repoManagement` (off selects `disable-repo-management`): drops the
##   `navi repo` subcommands, which clone cheat-sheet repositories with
##   `git`.
##
## Spack's `navi` (2.20.1, a generic `cargo install`) has no variants.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## upstream `Cargo.lock` (132), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/navi --tool-provisioning=path` with rustc/cargo 1.99.1
## and gcc 16.2.0 from nixpkgs on `PATH`; the executable answers
## `navi 2.24.0` and `navi widget zsh` prints the widget.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NaviVersion* = "2.24.0"
  NaviCrateUrl* =
    "https://static.crates.io/crates/navi/navi-" & NaviVersion & ".crate"
  NaviCrateSha256* =
    "f34c1bb044007957e74ab225c01efa9de45a73329968626efa0c48b5395a1da9"
    ## crates.io's published checksum for navi 2.24.0.
  NaviCommandExecutionKey* = "package.naviSource.commandExecution"
  NaviRepoManagementKey* = "package.naviSource.repoManagement"

func naviFeatures*(commandExecution, repoManagement: bool): seq[string] =
  ## The cargo features for the configurables: upstream's features are
  ## opt-OUTS, so a configurable that is on adds nothing.
  if not commandExecution:
    result.add("disable-command-execution")
  if not repoManagement:
    result.add("disable-repo-management")

proc naviConfiguredFeatures*(): seq[string] =
  ## The features this build asks for, read through the key-only reader so
  ## a misspelt key fails instead of answering with a default.
  naviFeatures(readConfigurable[bool](NaviCommandExecutionKey),
               readConfigurable[bool](NaviRepoManagementKey))

package naviSource:
  versions:
    "2.24.0":
      sourceRevision = "v" & NaviVersion
      sourceUrl = NaviCrateUrl
      sourceRepository = "https://github.com/denisidoro/navi.git"

  fetch:
    url: NaviCrateUrl
    sha256: NaviCrateSha256
    # A `.crate` wraps its tree in one `navi-2.24.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links the executable through `cc` from PATH (decision 35).
    "gcc >=11"

  config:
    ## Run the selected command. Off builds upstream's
    ## `disable-command-execution` feature: navi only prints it.
    commandExecution: bool = true
    ## Keep the `navi repo` subcommands. Off builds upstream's
    ## `disable-repo-management` feature.
    repoManagement: bool = true

  executable navi:
    discard

  build:
    setCurrentOwningPackageOverride("naviSource")
    try:
      let pkg = cargo_package(features = naviConfiguredFeatures())
      discard pkg.executable("navi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
