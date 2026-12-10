## `glow` from source -- renders Markdown in the terminal.
##
## Builds `glow` from upstream's release source archive, as one realization
## of `packages/interfaces/glow`.
##
## ## What the version pins
##
## 3.1.0, upstream's latest release (2026-12-01, tag `v3.1.0`, commit
## 6ede681f). The source is `glow-3.1.0.tar.gz`, the source archive upstream
## attaches to the release; its files sit at the archive's root (no wrapping
## directory), so nothing is stripped. Digest source: upstream's
## `checksums.txt` for the release; the downloaded bytes matched it.
##
## Build status: not built. The module's `go.mod` requires Go 1.27.4, newer
## than the Go releases the pinned engine's `go` package offers today.
##
## ## The module and its closure
##
## The module path is `charm.land/glow/v3` (a vanity path, not the GitHub
## repository) and the main package is the module root. As for every Go
## recipe here, the closure is pinned by the `go.sum` inside the archive and
## verified by `go mod download`.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/gl/glow/package.nix`, `buildGoModule`) and Spack
## (`glow`, Go build system) both build the module root with
## `-X main.Version=<version>`; Nixpkgs adds `-s -w`. Upstream's release
## build (charmbracelet's shared goreleaser config) uses `-s -w`,
## `main.Version`, `main.CommitSHA` and `CGO_ENABLED=0`. This recipe uses
## upstream's flags, so `glow --version` reads `glow version 3.1.0 (6ede681)`
## as the release binary does. Neither exposes an option, so this recipe has
## no `config:` options. Both generate shell completions after the build;
## this recipe publishes the command only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GlowVersion* = "3.1.0"
  GlowCommit* = "6ede681f674bf55802295860dd53cd43cdbfb50e"
  GlowSourceUrl* = "https://github.com/charmbracelet/glow/releases/download/v" &
    GlowVersion & "/glow-" & GlowVersion & ".tar.gz"
  GlowSourceSha256* =
    "9a4156091df22c97655713d9d1215b4a106cea51740e72afac759330b7d485f2"
    ## Upstream's `checksums.txt` line for the source archive.
  GlowLdflags* = "-s -w -X main.Version=" & GlowVersion &
    " -X main.CommitSHA=" & GlowCommit

package glowSource:
  versions:
    "3.1.0":
      sourceRevision = "v" & GlowVersion
      sourceUrl = GlowSourceUrl
      sourceRepository = "https://github.com/charmbracelet/glow.git"

  fetch:
    url: GlowSourceUrl
    sha256: GlowSourceSha256
    # The release source archive has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod`'s `go` line; cgo is off, so no C compiler is involved.
    "go >=1.27.4"

  config:
    discard

  executable glow:
    discard

  build:
    setCurrentOwningPackageOverride("glowSource")
    try:
      let pkg = go_package(
        binaryName = "glow",
        mainPackage = ".",
        ldflags = GlowLdflags)
      discard pkg.executable("glow")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
