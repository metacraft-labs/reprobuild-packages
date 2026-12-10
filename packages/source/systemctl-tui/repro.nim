## `systemctl-tui` from source: the terminal UI for systemd units and their
## logs (rgwood/systemctl-tui). It realizes the `systemctl-tui` interface in
## `packages/interfaces/systemctl-tui`.
##
## ## What the version pins
##
## 0.8.0, upstream's latest release (tag `v0.8.0`, commit 36dac287,
## 2026-07-27), the same version the interface's Linux x86_64 release archive
## carries.
##
## crates.io stops at 0.7.0. In 0.8.0 the code became a Cargo workspace whose
## `systemctl-tui` crate depends on `systemctl-ui-core`, a path dependency
## that was never published, so no `.crate` exists for 0.8.0. The source is
## therefore a `git archive` of the tagged commit, fetched over https, which is
## how `packages/source/llm-api-proxy` takes its workspace too. Upstream
## publishes no checksum for its sources. The SHA-256 below was computed over
## `git archive --format=tar 36dac287...` made from a clone of upstream, and
## git 2.43.0 and 2.53.0 write the same bytes. Those bytes depend on git's tar
## writer as well as on the tree, so after a git upgrade, check a mismatch
## against the tree first: `git rev-parse 36dac287^{tree}` is
## `SystemctlTuiTreeId`, whatever git wrote the archive.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crates.io package in
## the workspace's `Cargo.lock` (340). It was generated with
## `tools/cargo_vendor_manifest.nim` from that lock. Cargo resolves the whole
## workspace even when it builds one member, so the GTK 4 crates of the
## workspace's early-preview GUI member (`systemctl-gui`, `publish = false`)
## are vendored as well. They are never compiled: the build selects the
## `systemctl-tui` member. Nothing the text UI compiles is C. It reaches
## systemd through zbus, a pure-Rust D-Bus client, so it needs no libsystemd
## or libdbus. `gcc` is the linker driver rustc runs. The lock pins
## `pin-project-lite 0.2.17`, which crates.io has since yanked. A yanked crate
## still downloads, and `--locked` builds it with a warning. The highest
## `rust-version` any locked crate declares is 1.88.
##
## ## Prior art and options
##
## nixpkgs `pkgs/by-name/sy/systemctl-tui/package.nix` builds the same tag
## with `buildRustPackage`: default workspace members only (the GUI is not
## built), no features, no patches. Spack has no systemctl-tui package. No
## crate in the workspace declares a cargo feature, so the recipe exposes no
## option, and, like nixpkgs, it does not build the GUI member.
##
## Built in the cloud sandbox (V2): a path-mode build vendored the 340
## crates, ran `cargo build --release --locked --offline` for the
## `systemctl-tui` member, and the installed binary printed
## `systemctl-tui 0.8.0`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SystemctlTuiVersion* = "0.8.0"
  SystemctlTuiTag* = "v" & SystemctlTuiVersion
  SystemctlTuiCommit* = "36dac28777c21f031885fb65f62f3fc89f593d7f"
  SystemctlTuiRepository* = "https://github.com/rgwood/systemctl-tui"
  SystemctlTuiGitUrl* = SystemctlTuiRepository & ".git"
  SystemctlTuiArchiveSha256* =
    "07a5c5bc9e58fe7f699f0e4329eeb96fb9f51a0715c28b9bf9c6a00a2ab0144d"
    ## `git archive --format=tar <SystemctlTuiCommit> | sha256sum`.
  SystemctlTuiTreeId* = "1e27b266e35555f2b9ab433a6c0ce03a958dfa8e"
  SystemctlTuiMember* = "systemctl-tui"
    ## The workspace member this recipe builds, at `crates/systemctl-tui`.
  SystemctlTuiNativeBuildDeps* = [
    "cargo >=1.88",
    "rustc >=1.88",
    # rustc links through the `cc` driver; no crate in the closure compiles C.
    "gcc >=11",
    # The source is a `git archive` of the pinned commit.
    "git",
    # The vendor step unpacks the `.crate` gzip tarballs (tar execs gzip).
    "tar",
    "gzip",
  ]

package systemctlTuiSource:
  versions:
    "0.8.0":
      sourceRevision = SystemctlTuiTag
      sourceUrl = SystemctlTuiRepository
      sourceRepository = SystemctlTuiRepository

  fetch:
    gitUrl: SystemctlTuiGitUrl
    gitRevision: SystemctlTuiCommit
    sha256: SystemctlTuiArchiveSha256
    # `git archive` has no top-level directory, unlike a release tarball, so
    # the workspace root lands at `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    "cargo >=1.88"
    "rustc >=1.88"
    "gcc >=11"
    "git"
    "tar"
    "gzip"

  config:
    discard

  executable `systemctl-tui`:
    discard

  build:
    setCurrentOwningPackageOverride("systemctlTuiSource")
    try:
      let pkg = cargo_package(
        package = SystemctlTuiMember,
        installPath = "crates/" & SystemctlTuiMember)
      discard pkg.executable("systemctl-tui")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
