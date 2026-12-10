## `nats-server` from source: the NATS message broker.
##
## NATS is the publish/subscribe and request/reply broker (with JetStream
## persistence) that developers start locally beside the services they work
## on. The server is one Go module whose main package is the repository
## root, so this is the plain `from-source-go` shape: one command, no cgo.
##
## ## What the version pins
##
## 2.15.3, upstream's latest stable release, the same version the
## `packages/interfaces/nats-server` release-archive arm fetches. The module
## (`github.com/nats-io/nats-server/v2`) declares `go 1.26.0`, so the
## recipe needs a 1.26 toolchain.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v2.15.3`,
##   commit 2a9066eb57ff, through `gzip -n`); it equals the digest Homebrew
##   records for the same archive URL, and the unpacked tree equals the
##   source hash Nixpkgs pins.
## * Build: built in the cloud sandbox (V2), 2026-12-10: a path-mode
##   `repro build` with Go 1.26.11, then `nats-server --version` and one
##   message published and received through it on a loopback port.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/na/nats-server`) builds the root package with
## `buildGoModule` and no ldflags; Spack has no package. Upstream's release
## build (goreleaser) is `CGO_ENABLED=0 -trimpath` with
## `-X server.serverVersion=<tag> -X server.gitCommit=<short commit>`.
## `nats-server --version` prints the compiled-in `server.VERSION`
## constant either way; the recipe stamps the commit too, so `/varz` and
## the startup log report the commit the release was built from instead of
## an empty one.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NatsServerVersion* = "2.15.3"
  NatsServerCommit* = "2a9066e"
    ## The commit tag `v2.15.3` points at, abbreviated as upstream's
    ## goreleaser `{{.ShortCommit}}` writes it. A tag archive carries no
    ## `.git`, so the build cannot read it.
  NatsServerSourceUrl* =
    "https://github.com/nats-io/nats-server/archive/refs/tags/v" &
      NatsServerVersion & ".tar.gz"
  NatsServerSourceSha256* =
    "034a2a7535d67ae6f28962976a530dad1bd912dd2d9af05a3990f3b7e674008e"
  NatsServerLdflags* =
    "-X github.com/nats-io/nats-server/v2/server.serverVersion=v" &
      NatsServerVersion &
      " -X github.com/nats-io/nats-server/v2/server.gitCommit=" &
      NatsServerCommit

package natsServerSource:
  versions:
    "2.15.3":
      sourceRevision = "v" & NatsServerVersion
      sourceUrl = NatsServerSourceUrl
      sourceRepository = "https://github.com/nats-io/nats-server.git"

  fetch:
    url: NatsServerSourceUrl
    sha256: NatsServerSourceSha256
    # The tag archive wraps its tree in `nats-server-<version>/`; one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`, a minimum toolchain since Go 1.21.
    # cgo is off, so the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable `nats-server`:
    discard

  build:
    setCurrentOwningPackageOverride("natsServerSource")
    try:
      let pkg = go_package(
        binaryName = "nats-server",
        # The server's main package is the module root.
        mainPackage = ".",
        ldflags = NatsServerLdflags,
      )
      discard pkg.executable("nats-server")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
