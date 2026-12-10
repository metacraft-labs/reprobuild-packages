## `resticprofile` from source: the restic profile manager, one static
## pure-Go executable.
##
## resticprofile (creativeprojects/resticprofile) turns configuration
## profiles into `restic` invocations and schedules. It does not contain
## restic: the `restic` executable must be on `PATH`, or named in the
## profile, when it runs (see `packages/interfaces/resticprofile`).
##
## Status: built in the cloud sandbox (V2). `repro build
## --tool-provisioning=path`, with Go 1.27.4, built it in 3 minutes
## (2026-12-10), a static executable; `resticprofile version` printed
## `resticprofile version 0.35.0 commit
## bd76ee376a908b55a36ba288aeb7504b9ec66860`.
##
## ## What the version pins
##
## 0.35.0, upstream's newest release tag (commit
## bd76ee376a908b55a36ba288aeb7504b9ec66860, 2026-11-20), the same version
## `packages/interfaces/resticprofile` fetches as a release archive.
##
## The source says `version = "0.35.0-dev"` until a release build overrides
## it, so the recipe stamps `main.version` and `main.commit` with `-X` as
## upstream's release build does (goreleaser's default ldflags, with `-s -w`
## as there). `main.date` and `main.builtBy` stay unset: a build date would
## make every build different, and only `resticprofile version --verbose`
## shows them, as two empty fields.
##
## ## The `selfUpdate` option
##
## Upstream's default build carries a `self-update` command that downloads
## the newest release from GitHub and overwrites its own executable;
## upstream also publishes builds without it, made with the build tag
## `no_self_update` (`update.go` is the only file the tag removes). A program
## realized into the store must not replace itself, and its version is the
## one this recipe pins, so the option defaults to off and the build passes
## the tag; the release archive `packages/interfaces/resticprofile` pins is
## the matching `no_self_update` build. `selfUpdate = true` builds
## upstream's default instead.
##
## ## Where the source digest comes from
##
## GitHub's archive endpoint refused the sandbox this recipe was written in,
## so `ResticprofileSourceSha256` was computed over the tag archive as
## `git archive` produces it from a clone at the tag commit:
##
##     git archive --format=tar --prefix=resticprofile-0.35.0/ v0.35.0 | gzip -cn
##
## It equals the SHA-256 that Homebrew's `resticprofile` formula publishes
## for this same URL, which Homebrew took over the bytes GitHub serves.
## Upstream publishes no checksum for its source.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`. Upstream's release
## also runs `go generate ./...`, which only builds test helpers under
## `testhelpers/`; the command itself needs nothing generated.
##
## ## Toolchain
##
## `go.mod` declares `go 1.27.3` (since 0.34.0; 0.33.1 declared 1.26.2), a
## minimum toolchain. The catalog's `go` carries no 1.27 release yet, so in
## the Nix and tarball modes this recipe resolves only once it does; in path
## mode it builds with a Go 1.27 on `PATH`. Upstream builds with
## `CGO_ENABLED=0`, and no package the command imports needs cgo, so no C
## compiler is involved.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/re/resticprofile/package.nix` at
## 9191d4455f789bd4cfb54cf629f44ab75a88dd60 still builds 0.33.1 with
## `buildGoModule`. Its ldflags stamp `main.version` and `main.commit` (the
## tag ref rather than a commit) and set `main.date=unknown` and
## `main.builtBy=nixpkgs`; this recipe stamps the first two, the commit as
## its SHA, and leaves the others unset (above). nixpkgs patches the source
## to run its own `restic` and `bash` from the store; this recipe does not,
## because the catalog has no `restic` identity to point at, so `restic` is
## taken from the profile's `restic-binary`, the usual install directories
## or `PATH`, as upstream's builds do. nixpkgs passes no build tags, so its
## build keeps `self-update`, and it exposes no option for it. Spack has no
## `resticprofile` package (spack-packages
## e5b03c0c3eaf569a37532123279fefe079da17aa). The `selfUpdate` option thus
## mirrors no Nix or Spack option: it selects between upstream's own two
## release builds.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ResticprofileVersion* = "0.35.0"
  ResticprofileCommit* = "bd76ee376a908b55a36ba288aeb7504b9ec66860"
    ## The commit tag `v0.35.0` points at.
  ResticprofileSourceUrl* =
    "https://github.com/creativeprojects/resticprofile/archive/refs/tags/v" &
    ResticprofileVersion & ".tar.gz"
  ResticprofileSourceSha256* =
    "890e768a98948a85f5f7594a666784159209423f3688bf87b3f9c103b3c735f7"
  ResticprofileLdflags* =
    "-s -w -X main.version=" & ResticprofileVersion &
    " -X main.commit=" & ResticprofileCommit
  ResticprofileSelfUpdateConfigKey* =
    "package.resticprofileSource.selfUpdate"
    ## The key of the `selfUpdate` configurable the `config:` block declares.
  ResticprofileNoSelfUpdateTag* = "no_self_update"

proc resticprofileBuildTags*(selfUpdate: bool): seq[string] =
  ## The Go build tags for a build with or without the `self-update`
  ## command. Rendered by one function so the build and its test agree.
  if selfUpdate: @[]
  else: @[ResticprofileNoSelfUpdateTag]

proc resticprofileSelfUpdateRequested*(): bool =
  ## The `selfUpdate` configurable, `false` unless overridden. Read through
  ## the key-only reader, so a misspelt key fails instead of quietly
  ## answering with the default.
  readConfigurable[bool](ResticprofileSelfUpdateConfigKey)

package resticprofileSource:
  versions:
    "0.35.0":
      sourceRevision = "v" & ResticprofileVersion
      sourceUrl = ResticprofileSourceUrl
      sourceRepository =
        "https://github.com/creativeprojects/resticprofile.git"

  fetch:
    url: ResticprofileSourceUrl
    sha256: ResticprofileSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. The
    # floor is `go.mod`'s `go 1.27.3` line (see the header).
    "go >=1.27.3"

  config:
    ## Build the `self-update` command in (upstream's default build). Off:
    ## a store-realized executable must not replace itself.
    selfUpdate: bool = false

  executable resticprofile:
    discard

  build:
    setCurrentOwningPackageOverride("resticprofileSource")
    try:
      # The command's main package is the module root (`main.go`).
      let pkg = go_package(binaryName = "resticprofile", mainPackage = ".",
        ldflags = ResticprofileLdflags,
        tags = resticprofileBuildTags(resticprofileSelfUpdateRequested()))
      discard pkg.executable("resticprofile")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `restic` is needed at run time and found on `PATH`; the catalog has no
    # `restic` identity to name here yet.
    discard
