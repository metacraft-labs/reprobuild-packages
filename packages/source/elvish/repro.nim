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
## source tarball of its own, only GitHub's tag archive, and `go_package`
## fetches a tarball over HTTP (it has no git-archive fetch). The recipe
## therefore takes Debian's copy of the release, `elvish_0.21.0.orig.tar.gz`:
## its SHA-256 is the one Debian publishes in `elvish_0.21.0-2.dsc`
## (`Checksums-Sha256`), it matches the file downloaded on 2026-12-10, and
## its extracted tree is identical, file for file, to `git archive` of the
## tagged commit. Should the file leave Debian's pool, snapshot.debian.org
## keeps it under the same name and digest.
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
## Built in the cloud sandbox (V2): `repro build packages/source/elvish
## --tool-provisioning=path` on Linux x86_64 with Go 1.27.4, giving a
## static executable whose `elvish -version` reports 0.21.0.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ElvishVersion* = "0.21.0"
  ElvishGitUrl* = "https://github.com/elves/elvish.git"
  ElvishCommit* = "b22e1b921ec1edcd94035b980cec0db482451138"
    ## The commit tag `v0.21.0` names; the tarball's tree is this commit's.
  ElvishSourceUrl* =
    "https://deb.debian.org/debian/pool/main/e/elvish/elvish_" &
    ElvishVersion & ".orig.tar.gz"
  ElvishSourceSha256* =
    "d5c4ab93d1b26929a3fdaf0688efab4b30f33e33a8c467f48cd3af7588b9626a"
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
      sourceUrl = ElvishSourceUrl
      sourceRepository = ElvishGitUrl

  fetch:
    url: ElvishSourceUrl
    sha256: ElvishSourceSha256
    # The tarball wraps its tree in one `elvish-0.21.0/` directory.
    extractStrip: 1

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
