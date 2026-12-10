## `ijq` from source.
##
## Interactive jq (`packages/interfaces/ijq`), developed on Codeberg. The
## Go module is `codeberg.org/gpanders/ijq`, and its one command is the main
## package at the module root.
##
## ## The source
##
## Codeberg's archive of the `v1.4.2` tag, which wraps the tree in one
## `ijq/` directory, so one component of strip lands `go.mod` at `src/`.
## Upstream publishes no checksum for it; the SHA-256 below was computed over
## the archive downloaded from Codeberg (2026-12-10, twice, byte-identical),
## and its contents are, file for file, the tree of commit
## `2365425ce2cfc0b049485d8808ea0d308cca587f`, which the annotated tag
## names. Codeberg generates the archive from the repository, so a mismatch
## after the forge regenerates it is checked against that commit first.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`, as for
## every `go_package` recipe (see `packages/source/shfmt`). Pure Go, so `cgo`
## stays off and no C compiler is declared. `go.mod` says `go 1.26`: a
## minimum, not a preference (the code uses `reflect.Value.Fields`, new in
## Go 1.26).
##
## ## jq at run time
##
## ijq evaluates the filter by running the `jq` executable, which it finds on
## `PATH` unless `-jqbin` or the `jq-bin` setting names another, and it
## exits with an error when there is none. `jq` is therefore a run-time
## dependency of the package.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/ij/ijq/package.nix`, 1.4.2 on nixos-unstable)
## builds the same main package with the same link flags, upstream's own
## (`-s -w -X main.Version=<version>`, without which `ijq -V` prints an
## empty version). Two differences:
##
## * nixpkgs wraps the executable so that its own `jq` comes first on
##   `PATH`; this recipe declares `jq` as a run-time dependency instead,
##   which is how the catalog states that one package's command runs
##   another's.
## * nixpkgs builds the man page from `ijq.1.scd` with `scdoc` and installs
##   it. This catalog has no `scdoc`, and `go_package` installs the
##   executable only, so this recipe does not.
##
## Spack has no package for it.
##
## ## What the version pins
##
## 1.4.2, the version the release-archive arm of `packages/interfaces/ijq`
## fetches: an alternative realization of one package, not a second package.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## --tool-provisioning=path packages/source/ijq` with reprobuild 053c9e1 and
## Go 1.27.4 completed all five actions in 145 s. The static executable
## reports `ijq 1.4.2`; driven through a pseudo-terminal with the filter
## `.message` over a three-line NDJSON log, it ran `jq` from `PATH` and
## wrote the three messages to standard output when Return was pressed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IjqVersion* = "1.4.2"
  IjqCommit* = "2365425ce2cfc0b049485d8808ea0d308cca587f"
    ## What the annotated tag `v1.4.2` names.
  IjqSourceUrl* =
    "https://codeberg.org/gpanders/ijq/archive/v" & IjqVersion & ".tar.gz"
  IjqSourceSha256* =
    "1c19df50facbf5374fbd6fc04edb20437e2605c712b592a8fb5dfed033fead5c"

package ijqSource:
  versions:
    "1.4.2":
      sourceRevision = "v" & IjqVersion
      sourceUrl = IjqSourceUrl
      sourceRepository = "https://codeberg.org/gpanders/ijq.git"

  fetch:
    url: IjqSourceUrl
    sha256: IjqSourceSha256
    # Codeberg's tag archive wraps its tree in one `ijq/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26`: a minimum, not a preference. `cgo` is off,
    # so this is the whole toolchain.
    "go >=1.26"

  config:
    discard

  executable ijq:
    discard

  build:
    setCurrentOwningPackageOverride("ijqSource")
    try:
      let pkg = go_package(
        binaryName = "ijq",
        mainPackage = ".",
        # Upstream's own release flags. `main.Version` is empty unless the
        # link sets it, and `ijq -V` prints it.
        ldflags = "-s -w -X main.Version=" & IjqVersion,
      )
      discard pkg.executable("ijq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ijq runs `jq` to evaluate every filter.
    "jq"
