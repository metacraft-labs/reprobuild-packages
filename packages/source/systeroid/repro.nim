## `systeroid` from source.
##
## systeroid is a `sysctl` replacement that also explains each kernel
## parameter, from the kernel's own documentation when the host has it
## installed. The source is a Cargo workspace of three members: the library
## `systeroid-core` and the two commands built on it, `systeroid` (the
## `sysctl`-style CLI) and `systeroid-tui` (a terminal UI). Linux only.
##
## ## Source and digest
##
## The tagged workspace, release 0.4.6 (tag `v0.4.6`, 2025-09-07, commit
## `95ded6c39a51d565e12ffb0abfe0d7a8cc6dd9e4`), taken as a `git archive` of
## that commit. The two commands are published to crates.io as separate
## crates, but each crate builds one command, while the workspace builds
## both from one lock; upstream publishes no source tarball beside its
## release binaries.
##
## The SHA-256 is that of `git archive --format=tar <commit>`, computed
## here (2026-12-10) over the archive written exactly as the fetch step
## writes it, with git 2.43.0 and again with git 2.53.0, which agree;
## upstream publishes no digest for it. The archive's bytes depend on git's
## tar writer as well as on the tree, so a mismatch after a git upgrade is
## checked against the tree first: `git rev-parse <commit>^{tree}` is
## `SysteroidTreeId`, whatever git wrote the archive. The extracted tree's
## Nix hash, `sha256-Ip5zFyCMtTwfgY/XoHPOJq7VGCjZWVAgnjf6QsTG9go=`, is the
## one Nixpkgs pins for the same tag.
##
## ## What the closure needs
##
## 194 crates, all from crates.io, pinned by the `cargo-vendor.manifest`
## beside this file, which `nim r tools/cargo_vendor_manifest.nim
## <Cargo.lock>` generated from the workspace's `Cargo.lock` (every locked
## crate, including those only other platforms compile). The build is
## `cargo build --release --locked --offline` of the whole workspace, with
## the workspace's release profile (LTO, one codegen unit).
##
## No crate compiles C on Linux. `cc` is in the lock only for
## `iana-time-zone-haiku`, which only Haiku compiles. The TUI's clipboard
## stack (`copypasta-ext` 0.4.4) puts the `pkg-config` crate into two build
## scripts, but with the `dlopen` feature they resolve with, those scripts
## return before probing anything: neither `pkg-config` nor a Wayland or X11
## development package is a build input. The C compiler driver below is the
## linker rustc runs.
##
## ## Two commands, two installs
##
## `cargo install` places one workspace member per call, so the build
## installs `systeroid` through `cargo_package` and `systeroid-tui` through
## a second `cargo install`, ordered after the same workspace compile and
## sharing its target directory, into a staging tree of its own. Both
## commands are published; the install-tree mirror carries the first. The
## second install does not carry a cross target, so the recipe builds for
## the host only and refuses `--target` by name.
##
## ## Kernel documentation
##
## The explanations come from the kernel's documentation, which systeroid
## looks for at run time under `/usr/share/doc/linux*` and
## `/usr/share/doc/kernel-doc-*`, or wherever `--docs` or `KERNEL_DOCS`
## points. Nixpkgs patches the search to its `linux-doc` package; this
## recipe leaves the search as upstream wrote it, so the build has no
## dependency on a kernel source tree. Without the documentation the
## commands still read and write parameters.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/sy/systeroid/package.nix`) builds the same
## version's whole workspace with default features and no override options,
## and this recipe has none either: the one optional feature, the TUI's
## clipboard support, is on by default and needs no build input. Nixpkgs'
## `libxcb` build input is not linked by this build, and its `linux-doc`
## substitution is described above. Spack has no systeroid package.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/systeroid --tool-provisioning=path` (repro 0.2.38) with
## rustc and cargo 1.97.0 and gcc 15.2.0 on PATH vendored the 194 crates
## from the manifest, compiled the workspace offline and staged both
## commands, each linking only libgcc_s and libc. `systeroid --version`
## prints `systeroid 0.4.6`, `systeroid-tui --version` prints
## `systeroid-tui 0.4.6`, and `systeroid kernel.ostype` reads the parameter.

import std/os

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/packages/cargo as cargo_module
import repro_dsl_stdlib/types/package_result

const
  SysteroidVersion* = "0.4.6"
  SysteroidCommit* = "95ded6c39a51d565e12ffb0abfe0d7a8cc6dd9e4"
  SysteroidGitUrl* = "https://github.com/orhun/systeroid.git"
  SysteroidArchiveSha256* =
    "49a3a004a02e6c84b9a481919e8c0064adb6278a6e7bc752a4a867497847367b"
    ## `git archive --format=tar <commit> | sha256sum`, git 2.43.0 and
    ## 2.53.0.
  SysteroidTreeId* = "90d1426af043fa5841d2cb07793e2a09c166ba7b"
    ## `git rev-parse <commit>^{tree}`: what the archive must hold whatever
    ## git version wrote it.
  SysteroidCommands* = ["systeroid", "systeroid-tui"]
    ## The workspace members that are commands, each installed by its own
    ## `cargo install` from its member directory.

proc installWorkspaceMember(built: CargoPackageResult;
                            member: string): CargoPackageResult =
  ## `cargo install` of one more workspace member: ordered after the
  ## workspace compile `built` carries and reusing its target directory, so
  ## it places what that compile produced, into a staging tree of its own
  ## (one install edge per staging tree). The returned result differs from
  ## `built` in its install edge and staging tree only.
  ##
  ## Host builds only: `cargo_package` threads a cross target's triple and
  ## toolchain environment into its own edges, and this one carries
  ## neither, so a cross build is refused by name rather than left to
  ## install a host binary beside a target one.
  let triple = peekActiveCrossTarget().tripleOrEmpty()
  if triple.len > 0:
    raise newException(ValueError,
      "systeroidSource builds for the host only: the `" & member &
      "` install does not carry the cross target '" & triple & "'")
  let projectRoot = activeProviderProjectRoot()
  let destdir = built.destdir & "-" & member
  let installEdge = cargo_module.cargo.install(
    config = (if projectRoot.len > 0:
                cargoConfigDir(projectRoot) / "config.toml"
              else: ""),
    locked = true,
    offline = true,
    noTrack = true,
    force = true,
    path = "src" / member,
    root = destdir / "usr",
    targetDir = (if projectRoot.len > 0: cargoTargetDir(projectRoot)
                 else: CargoScratchSubdir / "target"),
    after = @[built.compileEdge])
  if projectRoot.len > 0:
    setRegisteredActionDeclaredOutputs(installEdge.id, @[destdir])
    setRegisteredActionReadOnlyRoots(installEdge.id, @[projectRoot / "src"])
  result = built
  result.installEdge = installEdge
  result.destdir = destdir

package systeroidSource:
  versions:
    "0.4.6":
      sourceRevision = SysteroidCommit
      sourceUrl = SysteroidGitUrl
      sourceRepository = SysteroidGitUrl

  fetch:
    gitUrl: SysteroidGitUrl
    gitRevision: SysteroidCommit
    sha256: SysteroidArchiveSha256
    # `git archive` has no top-level directory (a release tarball has one,
    # hence the default of 1): the workspace root lands at `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain this package needs. Its crate closure is pure
    # Rust on Linux, so no C library is compiled.
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"
    # The vendor step unpacks every `.crate`, a gzipped tarball, with
    # `tar -xzf`, and tar execs gzip. A recipe that fetches a `.crate` gets
    # gzip from its fetch; this one fetches a plain-tar `git archive`, so it
    # names gzip itself.
    "gzip"

  config:
    discard

  executable systeroid:
    discard

  executable `systeroid-tui`:
    discard

  build:
    setCurrentOwningPackageOverride("systeroidSource")
    try:
      # The compile builds the whole workspace; this install places the
      # `systeroid` member.
      let cli = cargo_package(installPath = SysteroidCommands[0])
      discard cli.executable(SysteroidCommands[0])
      let tui = installWorkspaceMember(cli, SysteroidCommands[1])
      discard tui.executable(SysteroidCommands[1])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
