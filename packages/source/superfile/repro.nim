## `superfile` from source: a terminal file manager whose command is `spf`.
##
## ## What the version pins
##
## 1.6.1, the latest stable release, the same version
## `packages/interfaces/superfile` fetches as a release binary: an
## alternative realization of one package, not a second package. The tag
## `v1.6.1` is annotated and points at commit
## `0352cc5a6637aa24c7a940018044e0a1a11992b1` (tree
## `8b9fcc4991dac62fda6ca1aa59c96324735c208f`).
##
## The source is a `git archive` of that commit rather than GitHub's tag
## tarball: the archive endpoint is not reachable from every build host,
## the git protocol is, and a commit pins the tree where a tag name can be
## moved. Digest source: bytes downloaded and hashed here, since upstream
## publishes no checksum for its source. `git archive --format=tar <commit>
## | sha256sum` gave the value below with git 2.43.0 and with git 2.53.0
## (2026-12-10). The tar writer's bytes can change with git itself; after a
## git upgrade a mismatch is checked against the tree id first.
##
## Not built: the contract test beside this file checks the declaration;
## no build of this recipe has run.
##
## ## How it builds
##
## The Go shape of `packages/source/shfmt`: `go mod download` verifies the
## module closure against the `go.sum` in the archive, then an offline
## `go build` with cgo off. That is upstream's own Linux build
## (`build.sh` and the release script run `CGO_ENABLED=0 go build`); the
## only cgo file in the module is macOS-only. `go.mod` declares
## `go 1.26.0`, hence the toolchain floor. The main package is the module
## root (`main.go`), and the binary is named `spf` as upstream's scripts
## name it. The version string is a constant in the source
## (`src/config/fixed_variable.go`), so no `-X` stamp is needed.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/su/superfile/package.nix`, at 1.6.0 there)
## builds with `buildGoModule` and `-s -w`, and installs the binary under
## the module's name, `superfile`. Not mirrored: `-s -w` only strips the
## symbol table and DWARF, which the catalog's Go recipes do not do and
## upstream's release build does not either, and the command keeps
## upstream's name `spf`, the one the release archive ships. Its check
## inputs (exiftool, zoxide) serve the test suite, which this recipe does
## not run. It has no override arguments to mirror. Spack has no
## superfile package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SuperfileVersion* = "1.6.1"
  SuperfileCommit* = "0352cc5a6637aa24c7a940018044e0a1a11992b1"
  SuperfileTreeId* = "8b9fcc4991dac62fda6ca1aa59c96324735c208f"
    ## `git rev-parse <commit>^{tree}`, independent of git's tar writer.
  SuperfileGitUrl* = "https://github.com/yorukot/superfile"
  SuperfileArchiveSha256* =
    "cc63e3a7d160836f00c22aee43ead2dacc50a856173251f84a9b5db0803700a2"

package superfileSource:
  versions:
    "1.6.1":
      sourceRevision = SuperfileCommit
      sourceUrl = SuperfileGitUrl
      sourceRepository = SuperfileGitUrl & ".git"

  fetch:
    gitUrl: SuperfileGitUrl
    gitRevision: SuperfileCommit
    sha256: SuperfileArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. The
    # fetch's `git` is added by the fetch itself.
    "go >=1.26"

  config:
    discard

  executable spf:
    discard

  build:
    setCurrentOwningPackageOverride("superfileSource")
    try:
      let pkg = go_package(binaryName = "spf", mainPackage = ".")
      discard pkg.executable("spf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
