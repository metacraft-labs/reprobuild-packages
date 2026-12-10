## `glab` from source -- the GitLab command-line client
## (gitlab.com/gitlab-org/cli).
##
## Source: upstream's own source archive for v1.138.0,
## `glab_1.138.0_source.tar.gz`, a release asset whose SHA-256 upstream
## publishes in the release's `checksums.txt`; the digest below is that
## checksum, and it matches the bytes downloaded on 2026-12-10. It is
## preferred over the `/-/archive/` tarball GitLab generates on request,
## whose bytes no checksum vouches for. The asset holds the tree of commit
## 5babdc6deb03fa7233f6ca7a59f3f1219d969de7 with no wrapping directory, plus
## the `vendor/` tree upstream's release adds. Not built by `repro`: `go.mod`
## asks for a Go newer than any the catalog offers (see "Build"). The same
## module download and `go build` flags, run by hand with go.dev's Go 1.27.4
## (2026-12-10), produced a `glab` that reports `glab 1.138.0 (5babdc6de)`.
##
## ## What the version pins
##
## 1.138.0, the version `packages/interfaces/glab` fetches as a release
## archive: an alternative realization of one package, not a second package.
##
## ## Build
##
## `go.mod` names the module `gitlab.com/gitlab-org/cli`, with `go 1.27.0`;
## the command lives at `./cmd/glab`. The build is pure Go: upstream releases
## with `CGO_ENABLED=0` and no build tags, which is what `go_package` does.
## `go_package` builds with `-mod=mod`, so the bundled `vendor/` is not read:
## the modules are downloaded and checked against `go.sum`, as for every Go
## recipe here.
##
## The version is stamped as upstream's release does: `main.version`
## (otherwise `DEV`; `glab --version` drops the leading `v`) and
## `main.commit`, the nine-character commit id the official binary prints.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/gl/glab/package.nix`, still at 1.135.0) builds
## `cmd/glab` with `buildGo127Module` and the same two stamps, then generates
## man pages and shell completions and wraps `glab` to default
## `GLAB_CHECK_UPDATE` and `GLAB_SEND_TELEMETRY` to 0. Spack
## (`glab/package.py`, at 1.109.0) builds `cmd/glab` with the version stamp
## and installs completions. Neither exposes a build option, so there is none
## to mirror. This recipe publishes the program only: `glab completion -s
## <shell>` produces completions at run time, and update checks and
## telemetry are the user's settings, not a build recipe's.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this archive, verified by `go mod download`; see
## `go_package`'s docstring.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GlabVersion* = "1.138.0"
  GlabCommit* = "5babdc6deb03fa7233f6ca7a59f3f1219d969de7"
  GlabSourceUrl = "https://gitlab.com/gitlab-org/cli/-/releases/v1.138.0/" &
    "downloads/glab_1.138.0_source.tar.gz"

package glabSource:
  versions:
    "1.138.0":
      sourceRevision = "v" & GlabVersion
      sourceUrl = GlabSourceUrl
      sourceRepository = "https://gitlab.com/gitlab-org/cli.git"

  fetch:
    url: GlabSourceUrl
    sha256: "9d94035b8f2e40c7a43bedc31db30ca35f3e7b46d59e19969c82ffc0716b8fda"
    # Upstream's source archive has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.27.0`: a minimum, not a preference.
    "go >=1.27"

  config:
    discard

  executable glab:
    discard

  build:
    setCurrentOwningPackageOverride("glabSource")
    try:
      let pkg = go_package(
        binaryName = "glab",
        mainPackage = "./cmd/glab",
        ldflags = "-X main.version=v" & GlabVersion &
          " -X main.commit=" & GlabCommit[0 ..< 9],
      )
      discard pkg.executable("glab")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
