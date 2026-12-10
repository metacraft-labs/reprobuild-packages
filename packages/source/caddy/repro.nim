## `caddy` from source: the web server with automatic HTTPS.
##
## ## What the version pins
##
## Caddy 2.11.9, the release `packages/interfaces/caddy` fetches as
## upstream's prebuilt archives: an alternative realization of one package,
## not a second package. The source is upstream's own release asset,
## `caddy_2.11.9_src.tar.gz`, which GoReleaser writes with no top-level
## directory (hence `extractStrip: 0`) and with the `vendor/` tree upstream
## builds from. Its `go.mod` says `go 1.26.0`.
##
## Digest: upstream publishes SHA-512 digests only
## (`caddy_2.11.9_checksums.txt`). The tarball was downloaded on 2026-12-10,
## its SHA-512 matched that file, and the SHA-256 below was computed over
## those same bytes. Built in the cloud sandbox (V2) on 2026-12-10:
## `repro build packages/source/caddy --tool-provisioning=path
## --tool-provisioning-for=go=tarball` with reprobuild 053c9e1a (0.2.38) and
## go.dev's Go 1.26.10 gave a static Linux x86_64 binary that answers
## `caddy --version` with `v2.11.9`.
##
## ## How the build follows upstream and nixpkgs
##
## * `./cmd/caddy`, the standard distribution: the main package that plugs
##   in `modules/standard`.
## * Build tags `nobadger`, `nomysql` and `nopgx`, upstream's GoReleaser
##   tags since 2.8.0, which nixpkgs also uses: they compile out the
##   Badger, MySQL and PostgreSQL backends of `github.com/smallstep/nosql`
##   (a dependency of Caddy's PKI app), which Caddy never opens.
## * `-s -w` as upstream links its releases, and
##   `-X github.com/caddyserver/caddy/v2.CustomVersion=v2.11.9`, nixpkgs'
##   stamp. Upstream builds Caddy as a dependency of a scratch module, so
##   Go's build information names the release; built as the main module
##   from this tarball it would read `(devel)`, and `CustomVersion` is the
##   variable upstream provides for packagers in exactly this case.
##
## nixpkgs also deletes `cmd/x509rootsfallback.go`, so Caddy uses only the
## host's CA store, and has no override argument of its own (`withPlugins`
## builds a different program). This recipe keeps the file, as upstream's
## own binaries do: `go_package` has no patch step, and the embedded roots
## are consulted only on a host that provides no CA store at all.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`, which
## fetches every module through the Go module proxy; see `go_package`'s
## docstring and `packages/source/shfmt`. `go_package` builds with
## `-mod=mod`, so the tarball's `vendor/` tree is not what the build reads.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CaddyVersion* = "2.11.9"
  CaddySourceSha256* =
    "b4d7ff3f58e9b87d8af06167577a0d57a6bd2567b28f5a6d39d32472d2b7a3d8"
  CaddySourceSha512* =
    "f1eff7f16c354620493e961e3ca93c0b6600b30fec682708b41d8ac13607975708bb4321cfd2398c534def3a9d6882c5e25911846b9453e31e7d0db1a998f814"
    ## Upstream's published digest of the same tarball, for the record.
  CaddyGoMinimum* = "1.26.0"
    ## `go.mod`'s `go` line: a minimum toolchain since Go 1.21.
  CaddyMainPackage* = "./cmd/caddy"
  CaddyTags* = @["nobadger", "nomysql", "nopgx"]
  CaddyLdflags* =
    "-s -w -X github.com/caddyserver/caddy/v2.CustomVersion=v" & CaddyVersion

package caddySource:
  versions:
    "2.11.9":
      sourceRevision = "v" & CaddyVersion
      sourceUrl = "https://github.com/caddyserver/caddy/releases/download/v" &
        CaddyVersion & "/caddy_" & CaddyVersion & "_src.tar.gz"
      sourceRepository = "https://github.com/caddyserver/caddy.git"

  fetch:
    url: "https://github.com/caddyserver/caddy/releases/download/v2.11.9/caddy_2.11.9_src.tar.gz"
    sha256: "b4d7ff3f58e9b87d8af06167577a0d57a6bd2567b28f5a6d39d32472d2b7a3d8"
    # GoReleaser's source archive has no top-level directory: `go.mod` is
    # at its root and lands at `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.0"

  config:
    discard

  executable caddy:
    discard

  build:
    setCurrentOwningPackageOverride("caddySource")
    try:
      let pkg = go_package(
        binaryName = "caddy",
        mainPackage = CaddyMainPackage,
        tags = CaddyTags,
        ldflags = CaddyLdflags)
      discard pkg.executable("caddy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
