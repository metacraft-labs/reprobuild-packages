## `sd` from source.
##
## sd, the find-and-replace command (chmln/sd). The command is `sd`; the
## crate that builds it is the `sd-cli` member of upstream's workspace (the
## other members are the `sd` library and a build-time `xtask` helper), so
## the build selects that member, as Nixpkgs' `cargoBuildFlags =
## [ "--package=sd-cli" ]` does.
##
## ## Where the source comes from
##
## Upstream tagged 1.1.0 (`v1.1.0`, commit `4a7b2165`) on GitHub but did not
## publish it to crates.io, whose newest `sd` is 1.0.0. The source is
## therefore a `git archive` of the tagged commit, the same fetch form
## `packages/source/llm-api-proxy` uses. The digest below was computed over
## the bytes of `git archive --format=tar 4a7b2165...` taken here with git
## 2.43.0; upstream publishes no checksum for its sources. The archive's
## bytes depend on git's tar writer as well as on the tree, so a mismatch
## after a git upgrade is checked against `SdTreeId` first.
##
## The tag's workspace manifest still says `version = "1.0.0"`, so the
## command this recipe builds reports `sd 1.0.0`. That is upstream's own
## string for the 1.1.0 release, not a wrong pin.
##
## ## What the closure needs
##
## 103 crates.io crates, all pure Rust: no `cc`, `cmake` or `bindgen` in
## the Linux build graph. The executable is still linked through a C
## compiler driver (rustc's default linker on gnu and darwin targets).
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sd/package.nix` (1.1.0, the same
## tag, `--package=sd-cli`, no feature flags). Spack has no `sd` package.
## Nixpkgs also installs the man page and completions from `gen/`; this
## recipe publishes the command only, like the catalog's other Rust CLIs.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` with
## `--tool-provisioning=path` (cargo and rustc 1.97.0, gcc 15.2) took 142 s;
## the built command reported `sd 1.0.0`, and `echo a:a | sd a b` printed
## `b:b`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SdVersion* = "1.1.0"
  SdCommit* = "4a7b216552d64134c0fa17a59b9d557d89019f0f"
    ## The commit `v1.1.0` points at (a lightweight tag).
  SdGitUrl* = "https://github.com/chmln/sd.git"
  SdArchiveSha256* =
    "a765934a385c3698efe9a9e3d46e6560043c469e554c1bac0eacbf1c97b07344"
    ## `git archive --format=tar <SdCommit> | sha256sum`, git 2.43.0.
  SdTreeId* = "69ca9920b923d57edc3dd36dc46ac4e026e55bd8"
    ## `git rev-parse <SdCommit>^{tree}`, whatever git wrote the archive.
  SdCargoPackage* = "sd-cli"
    ## The workspace member whose `[[bin]]` is `sd`.

package sdSource:
  versions:
    "1.1.0":
      sourceRevision = SdCommit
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
    # The Rust half of the toolchain. The tag's manifest needs edition 2024
    # (rust-version 1.86); the catalog's oldest rustc is newer.
    "cargo >=1.92"
    "rustc >=1.92"
    # The fetch clones the tagged commit and archives it.
    "git"
    # The vendor step unpacks the `.crate` gzip tarballs (`tar -xzf`, tar
    # execs gzip). A `.crate` source fetch brings both along; a git archive
    # fetch does not.
    "tar"
    "gzip"
    when not defined(windows):
      # rustc links a native executable through `cc` from PATH on gnu and
      # darwin targets, and an action's PATH holds only what the recipe
      # declares. On the msvc target the linker comes from the MSVC
      # environment the dev environment activates.
      "gcc >=11"

  config:
    discard

  executable sd:
    discard

  build:
    setCurrentOwningPackageOverride("sdSource")
    try:
      let pkg = cargo_package(package = SdCargoPackage,
                              installPath = SdCargoPackage)
      discard pkg.executable("sd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
