## git-cliff, the changelog generator, built from its crates.io release.
##
## Source: `git-cliff-2.14.2.crate`, the latest stable release (tag v2.14.2).
## Its SHA-256 is the checksum crates.io publishes for the release, and the
## bytes downloaded from static.crates.io match it. The crate carries
## upstream's `Cargo.lock`. Not built yet.
##
## The closure, 439 crates, is pinned in `cargo-vendor.manifest` beside this
## file, generated from that lockfile with `tools/cargo_vendor_manifest.nim`;
## every digest is the one the lockfile records, and `git-cliff-core` (the
## library the command is a front end to) is one of them. Nixpkgs does the
## same with `cargoHash`.
##
## Native code: git-cliff reads the repository through `git2`, so its
## closure is not pure Rust. `libgit2-sys`, `libz-sys` and `zstd-sys` compile
## the libgit2, zlib and zstd sources they bundle, and `ring` (rustls, for
## the remote integrations) compiles C and assembly; all of them through the
## `cc` crate, so `gcc` is declared beside `rustc` and `cargo`. Nixpkgs links
## its own `libgit2`, `zlib` and `zstd` through `pkg-config` instead. The
## catalog has no libgit2 recipe, and the build declares no `pkg-config`, so
## every `-sys` crate takes its bundled copy (their fallback when the probe
## finds nothing): the same versions upstream's own release binaries carry.
## The crate's MSRV is 1.88.
##
## Options, mirroring the crate's Cargo features (Spack has no git-cliff
## package; Nixpkgs builds the default features and exposes no override):
##
## - `integrations` (default on, upstream's default): the GitHub, GitLab,
##   Gitea, Bitbucket and Azure DevOps remotes, which fetch pull-request and
##   contributor metadata over HTTPS.
## - `updateInformer` (default on, upstream's default): the check for a newer
##   release that `git-cliff` makes when it starts.
##
## Upstream's `git-cliff-completions` and `git-cliff-mangen` helpers are
## built by the same `cargo install`; Nixpkgs runs them to install shell
## completions and a man page. This recipe exports the `git-cliff` command
## only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitCliffVersion* = "2.14.2"
  GitCliffSourceRepository* = "https://github.com/orhun/git-cliff"
  GitCliffCrateUrl* = "https://static.crates.io/crates/git-cliff/git-cliff-" &
    GitCliffVersion & ".crate"
  GitCliffCrateSha256* =
    "3cf0865d861e5b64a73ca527c62c1c566412ec1cc5a4ad5c5692650bfb0e2a79"
  GitCliffCrateCount* = 439
    ## Lines in `cargo-vendor.manifest`: every crates.io package of the
    ## crate's `Cargo.lock` except `git-cliff` itself.
  GitCliffNativeBuildDeps* = [
    "cargo >=1.88",
    "rustc >=1.88",
    "gcc >=11",
  ]
  GitCliffIntegrationsConfigKey* = "package.gitCliffSource.integrations"
  GitCliffUpdateInformerConfigKey* = "package.gitCliffSource.updateInformer"

func gitCliffCargoFeatures*(integrations: bool = true;
                            updateInformer: bool = true): seq[string] =
  ## The Cargo features of a build with the two options. The build turns
  ## the crate's default features off and names these instead, so with both
  ## options on it selects exactly upstream's defaults.
  if updateInformer:
    result.add("update-informer")
  if integrations:
    result.add("integrations")

proc gitCliffIntegrationsRequested*(): bool =
  readConfigurable[bool](GitCliffIntegrationsConfigKey)

proc gitCliffUpdateInformerRequested*(): bool =
  readConfigurable[bool](GitCliffUpdateInformerConfigKey)

package gitCliffSource:
  versions:
    "2.14.2":
      sourceRevision = "v" & GitCliffVersion
      sourceUrl = GitCliffCrateUrl
      sourceRepository = GitCliffSourceRepository & ".git"

  fetch:
    url: GitCliffCrateUrl
    sha256: GitCliffCrateSha256
    # A `.crate` wraps its tree in one `git-cliff-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.88"
    "rustc >=1.88"
    # The bundled libgit2, zlib and zstd, and ring, are compiled by the
    # `cc` crate; rustc also links the executable through `cc` from PATH,
    # and an action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    ## The remote integrations (GitHub, GitLab, Gitea, Bitbucket, Azure
    ## DevOps): Cargo feature `integrations`.
    integrations: bool = true
    ## The new-release check at start-up: Cargo feature `update-informer`.
    updateInformer: bool = true

  # Backticks because the name carries a hyphen (see `cargo-sort`).
  executable `git-cliff`:
    discard

  build:
    setCurrentOwningPackageOverride("gitCliffSource")
    try:
      let pkg = cargo_package(
        features = gitCliffCargoFeatures(gitCliffIntegrationsRequested(),
          gitCliffUpdateInformerRequested()),
        noDefaultFeatures = true)
      discard pkg.executable("git-cliff")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
