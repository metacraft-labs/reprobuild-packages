## `sd` from source.
##
## sd is the find-and-replace CLI (chmln/sd). This recipe realizes the
## `sd` interface (`packages/interfaces/sd`) by building the same release
## that interface's archive provides.
##
## ## What the version pins, and where the source comes from
##
## 1.1.0, upstream's newest release (tag `v1.1.0`, commit `4a7b2165`).
## Upstream did not publish 1.1.0 to crates.io (it stops at 1.0.0), so the
## source is the tagged tree itself: a `git archive` of the pinned commit,
## the form the fetch step produces for a `gitUrl:` source. Its SHA-256 was
## computed over `git archive --format=tar 4a7b2165...` of a clone taken
## from GitHub (git 2.43.0, twice, the same digest); the archive's bytes
## also depend on git's tar writer, so a mismatch after a git upgrade is
## checked against the tree first: `git rev-parse 4a7b2165^{tree}` is
## `SdTreeId`. Upstream publishes no checksum for its source.
##
## The 1.1.0 sources still carry the workspace version 1.0.0 (upstream did
## not bump it), so the built `sd --version` answers `sd 1.0.0`.
##
## ## The workspace
##
## 1.1.0 is a cargo workspace of three members: the `sd` library, the
## `sd-cli` package that builds the `sd` command, and an `xtask` helper
## that regenerates the man page and completions. Like nixpkgs
## (`cargoBuildFlags = [ "--package=sd-cli" ]`), the recipe builds and
## installs `sd-cli` alone. `cargo-vendor.manifest` beside this file pins
## every registry crate of the workspace's `Cargo.lock` (103; the three
## members are path packages), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The closure is pure
## Rust, so the only C tool is the linker driver.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/sd/sd/package.nix` builds the same tag the same
## way and installs the pre-generated man page and completions from `gen/`;
## this recipe installs the command only. Spack has no sd package.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/sd --tool-provisioning=path` with the engine of reprobuild
## 0.2.38, rustc and cargo 1.99 and gcc 16.2 from nixpkgs on PATH, default
## configuration. The built command's `--version` answered `sd 1.0.0` and
## `echo a | sd a b` printed `b`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SdVersion* = "1.1.0"
  SdGitUrl* = "https://github.com/chmln/sd.git"
  SdCommit* = "4a7b216552d64134c0fa17a59b9d557d89019f0f"
    ## The commit tag `v1.1.0` names (a lightweight tag).
  SdArchiveSha256* =
    "a765934a385c3698efe9a9e3d46e6560043c469e554c1bac0eacbf1c97b07344"
  SdTreeId* = "69ca9920b923d57edc3dd36dc46ac4e026e55bd8"
  SdCliPackage* = "sd-cli"
    ## The workspace member that builds the `sd` command.

package sdSource:
  versions:
    "1.1.0":
      sourceRevision = "v" & SdVersion
      sourceUrl = SdGitUrl
      sourceRepository = SdGitUrl

  fetch:
    gitUrl: SdGitUrl
    gitRevision: SdCommit
    sha256: SdArchiveSha256
    # `git archive` has no top-level directory: the workspace root lands at
    # `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares. The closure itself compiles no C.
    "gcc >=11"
    # The vendor step unpacks the closure's `.crate` gzip tarballs
    # (`tar -xzf`, and tar execs gzip). A crates.io source brings both in
    # through its own fetch; a `git archive` source is a plain tar, so this
    # recipe names them itself.
    "tar"
    "gzip"

  config:
    discard

  executable sd:
    discard

  build:
    setCurrentOwningPackageOverride("sdSource")
    try:
      let pkg = cargo_package(package = SdCliPackage,
        installPath = SdCliPackage)
      discard pkg.executable("sd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
