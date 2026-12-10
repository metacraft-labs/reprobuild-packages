## `kubectx` from source: the Go rewrite of kubectx, which switches the
## current kubectl context, and its companion `kubens`, which switches the
## current namespace. Two static executables from one module.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `kubectx --version` and `kubens --version` reported 0.11.0,
## and `kubectx` listed and switched the contexts of a local kubeconfig.
## The source digest is published by packagers and was matched here (see
## "The source digest" below); upstream publishes no checksum for its tag
## archives.
##
## ## What the version pins
##
## kubectx 0.11.0, upstream's latest release, from its tag archive (commit
## `KubectxCommit`): the same release `packages/interfaces/kubectx` fetches
## as binaries. `go.mod` declares `go 1.25.0`, a minimum toolchain
## (https://go.dev/doc/toolchain). The repository root also holds the
## frozen Bash scripts `kubectx` and `kubens`; the commands built here are
## the Go mains under `cmd/kubectx` and `cmd/kubens`, as upstream's release
## builds them.
##
## ## How the version is stamped
##
## Upstream's GoReleaser build (`.goreleaser.yml`) is `CGO_ENABLED=0` with
## GoReleaser's default flags, `-s -w -X main.version=0.11.0` (plus
## `main.commit`, `main.date` and `main.builtBy`, which neither command
## declares, so the linker drops them). Each command declares `version` in
## its own `package main` (`cmd/*/version.go`); without the flag
## `kubectx --version` prints `v0.0.0+unknown`. The recipe passes
## `-s -w -X main.version=0.11.0`, so both commands print `0.11.0` as the
## release binaries and Nixpkgs' build do.
##
## ## Options and prior art
##
## Nixpkgs (`pkgs/by-name/ku/kubectx/package.nix`) builds both commands with
## the same flags and exposes no option; it also installs upstream's Bash,
## Zsh and Fish completion files from `completion/`, which this recipe does
## not (the Go constructor stages commands only). Homebrew additionally
## links `kubectl-ctx` and `kubectl-ns`, the kubectl plugin names, which is
## a profile's choice rather than the package's. Spack has no kubectx
## package. No packager applies a patch or a build tag.
##
## ## The source digest
##
## `KubectxSourceSha256` is the digest Homebrew (`Formula/k/kubectx.rb`),
## the krew index (`plugins/ctx.yaml`) and MacPorts publish for this
## archive; Arch, Alpine and Gentoo record the matching SHA-512. github.com
## archive downloads are refused from the sandbox this recipe was written
## in, so the bytes were reproduced from the tag the way GitHub produces
## them (`git archive --prefix=kubectx-0.11.0/ v0.11.0 | gzip -cn`) and
## hash to the published values (527548 bytes, as MacPorts records).
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KubectxVersion* = "0.11.0"
  KubectxCommit* = "7605ca50c42eab0937bd3d4de825e0bcd120ba1f"
    ## The commit `refs/tags/v0.11.0` names (a lightweight tag).
  KubectxSourceSha256* =
    "1c8eb6b30c0067f89e5b2f9480865b0e3229a221fadddb644ce192d663c63907"
  KubectxLdflags* = "-s -w -X main.version=" & KubectxVersion
    ## `main.version` is declared by both commands' `package main`, so the
    ## one flag stamps each of them.
  KubectxCommands* = [
    ("kubectx", "./cmd/kubectx"),
    ("kubens", "./cmd/kubens"),
  ]

package kubectxSource:
  versions:
    "0.11.0":
      sourceRevision = "v" & KubectxVersion
      sourceUrl = "https://github.com/ahmetb/kubectx/archive/refs/tags/v" &
        KubectxVersion & ".tar.gz"
      sourceRepository = "https://github.com/ahmetb/kubectx.git"

  fetch:
    url: "https://github.com/ahmetb/kubectx/archive/refs/tags/v0.11.0.tar.gz"
    sha256: "1c8eb6b30c0067f89e5b2f9480865b0e3229a221fadddb644ce192d663c63907"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.25.0`: a minimum, not a preference. cgo is off,
    # so Go is the whole toolchain.
    "go >=1.25"

  config:
    discard

  executable kubectx:
    discard
  executable kubens:
    discard

  build:
    setCurrentOwningPackageOverride("kubectxSource")
    try:
      let pkg = go_package(
        binaryName = KubectxCommands[0][0],
        mainPackage = KubectxCommands[0][1],
        # One module, one verified closure: `kubens` is built by the same
        # edge into the same `usr/bin`.
        extraBinaries = @[KubectxCommands[1]],
        ldflags = KubectxLdflags,
        cgo = false)
      for (name, _) in KubectxCommands:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
