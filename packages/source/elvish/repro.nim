## Elvish from source: an expressive programming language and interactive
## shell whose pipelines carry structured values.
##
## Realizes the `elvish` interface (`packages/interfaces/elvish`), at the
## same version its release archives pin.
##
## ## Source and digest
##
## 0.21.0, the latest release (the Go module proxy's `@latest` for
## `src.elv.sh` names it, with commit `b22e1b92`). Upstream publishes no
## source tarball of its own, only GitHub's tag archive, so the recipe
## fetches the tagged commit with git and archives it (`gitUrl:` +
## `gitRevision:`, `extractStrip: 0`). The SHA-256 is over that
## `git archive --format=tar` output, computed on 2026-12-10 by running the
## same clone-and-archive steps as the fetch action.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/el/elvish/package.nix`) builds `cmd/elvish` with
## `buildGoModule`, cgo off by default and no checks. Its
## `-X src.elv.sh/pkg/buildinfo.Version==0.21.0` sets no variable that
## exists in 0.21.0: the version comes from the `VersionBase` constant, so
## this recipe passes no version flag and `elvish -version` still reports
## 0.21.0. Spack has no elvish package.
##
## Upstream's own release script builds with `CGO_ENABLED=0 -trimpath` and
## stamps a build variant into `buildinfo.BuildVariant`, which `-version`
## prints as `0.21.0+<variant>`. That is the one option this recipe
## exposes:
##
## * `buildVariant` (default empty, as in Nixpkgs): when set, passed as
##   `-X src.elv.sh/pkg/buildinfo.BuildVariant=<value>`. Upstream asks
##   distributors not to use `official`, which marks its own builds; the
##   recipe refuses that value.
##
## The Go closure is pinned by the `go.sum` inside the source and verified
## by `go mod download` (see `go_package`).
##
## Not built; checked by its contract test only.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ElvishVersion* = "0.21.0"
  ElvishGitUrl* = "https://github.com/elves/elvish.git"
  ElvishCommit* = "b22e1b921ec1edcd94035b980cec0db482451138"
    ## The commit tag `v0.21.0` names.
  ElvishArchiveSha256* =
    "8d131b17181b810d52b37038664146f774160c3a298762d5ea054529a03aa5b6"
  ElvishBuildVariantConfigKey* = "package.elvishSource.buildVariant"
    ## The key of the `buildVariant` configurable the `config:` block
    ## declares.

func elvishLdflags*(buildVariant = ""): string =
  ## The linker flags for one build variant. Rendered by a function so the
  ## build and the contract test cannot disagree.
  if buildVariant.len == 0:
    return ""
  if buildVariant == "official":
    raise newException(ValueError,
      "elvish: the build variant `official` is reserved for upstream's " &
      "own builds")
  if not buildVariant.allCharsInSet(Letters + Digits + {'.', '-', '_'}):
    raise newException(ValueError,
      "elvish: a build variant holds only letters, digits, `.`, `-` and " &
      "`_`, got `" & buildVariant & "`")
  "-X src.elv.sh/pkg/buildinfo.BuildVariant=" & buildVariant

proc elvishBuildVariantRequested*(): string =
  ## The `buildVariant` configurable, empty unless overridden. Read through
  ## the key-only reader, so a misspelt key fails instead of quietly
  ## answering with a default.
  readConfigurable[string](ElvishBuildVariantConfigKey)

package elvishSource:
  versions:
    "0.21.0":
      sourceRevision = "v" & ElvishVersion
      sourceUrl = ElvishGitUrl
      sourceRepository = ElvishGitUrl

  fetch:
    gitUrl: ElvishGitUrl
    gitRevision: ElvishCommit
    sha256: ElvishArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.21`. cgo is off, so no C compiler is involved.
    "go >=1.21"

  config:
    ## Appended to the version as `+<variant>` (`elvish -version`).
    buildVariant: string = ""

  executable elvish:
    discard

  build:
    setCurrentOwningPackageOverride("elvishSource")
    try:
      let pkg = go_package(
        binaryName = "elvish",
        mainPackage = "./cmd/elvish",
        ldflags = elvishLdflags(elvishBuildVariantRequested()),
      )
      discard pkg.executable("elvish")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
