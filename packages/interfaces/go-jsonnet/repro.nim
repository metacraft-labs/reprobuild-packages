## go-jsonnet -- the Go implementation of Jsonnet (google/go-jsonnet), the
## data-templating language Kubernetes and Grafana configurations are often
## written in. It publishes four commands: `jsonnet` (the evaluator),
## `jsonnetfmt` (the formatter), `jsonnet-lint` and `jsonnet-deps`.
##
## The package is `go-jsonnet`, after the implementation: the C++ one
## (google/jsonnet) is a different project that installs a `jsonnet` command
## too, and the two are not interchangeable builds of one source.
##
## The release assets are upstream's own for 0.22.0, built by its
## `.goreleaser.yml` with cgo off and named `go-jsonnet_<version>_<os>_<arch>`:
## a tar.gz on every platform, Windows included, for x86_64 and aarch64 on
## Linux, macOS and Windows. Each holds the four executables at its root
## beside `LICENSE` and `README.md`, so nothing is stripped. `executablePath`
## names the evaluator; the directory that holds it, which is what a
## realization puts on PATH, holds the other three.
##
## Version 0.22.0, the version `packages/source/go-jsonnet` builds from
## source. Every archive arm declares it, so a ranged `uses:` can select
## them. The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 0.21.0; it declares no version, so it serves only an unranged
## `uses:`.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `checksums.txt`, and matches the bytes downloaded on 2026-12-10,
## whose member lists were read to place `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GoJsonnetVersion = "0.22.0"
  GoJsonnetBase = "https://github.com/google/go-jsonnet/releases/download/v" &
    GoJsonnetVersion & "/go-jsonnet_" & GoJsonnetVersion & "_"

package `go-jsonnet`:
  provisioning:
    nixPackage "nixpkgs#go-jsonnet", executablePath = "bin/jsonnet",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GoJsonnetBase & "linux_amd64.tar.gz",
      sha256 = "e87a93ea44e34da92c15636205c7f2240bf3ac92d00ccb855dbb4e7e03ea6941",
      archiveType = "tar.gz",
      executablePath = "jsonnet",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":linux-x86_64:sha256:e87a93ea44e34da92c15636205c7f2240bf3ac92d00ccb855dbb4e7e03ea6941",
      version = GoJsonnetVersion

    tarball url = GoJsonnetBase & "linux_arm64.tar.gz",
      sha256 = "3016b049254cb92548ba99304b6f44ec3795e6173f908e3ce3c5add57243fe20",
      archiveType = "tar.gz",
      executablePath = "jsonnet",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":linux-aarch64:sha256:3016b049254cb92548ba99304b6f44ec3795e6173f908e3ce3c5add57243fe20",
      version = GoJsonnetVersion

    tarball url = GoJsonnetBase & "darwin_amd64.tar.gz",
      sha256 = "2ada40ece13e8b4e1f37c06315783110c84b496963b0b8b90809daf69df7dfc9",
      archiveType = "tar.gz",
      executablePath = "jsonnet",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":macos-x86_64:sha256:2ada40ece13e8b4e1f37c06315783110c84b496963b0b8b90809daf69df7dfc9",
      version = GoJsonnetVersion

    tarball url = GoJsonnetBase & "darwin_arm64.tar.gz",
      sha256 = "112534191b6e27f2ae01bb80c6ab82950fb7bf5772e2e81c5472f59a069700f5",
      archiveType = "tar.gz",
      executablePath = "jsonnet",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":macos-aarch64:sha256:112534191b6e27f2ae01bb80c6ab82950fb7bf5772e2e81c5472f59a069700f5",
      version = GoJsonnetVersion

    tarball url = GoJsonnetBase & "windows_amd64.tar.gz",
      sha256 = "277b83ddbe836a627dcde0655720aa42b02277fdf3a9cdaebeef2a53e98599b1",
      archiveType = "tar.gz",
      executablePath = "jsonnet.exe",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":windows-x86_64:sha256:277b83ddbe836a627dcde0655720aa42b02277fdf3a9cdaebeef2a53e98599b1",
      version = GoJsonnetVersion

    tarball url = GoJsonnetBase & "windows_arm64.tar.gz",
      sha256 = "663d4b9258e201ce9471a02e329167027e68bf4063192a937d83d8b6bac8b044",
      archiveType = "tar.gz",
      executablePath = "jsonnet.exe",
      packageId = "go-jsonnet@" & GoJsonnetVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:go-jsonnet@" & GoJsonnetVersion &
        ":windows-aarch64:sha256:663d4b9258e201ce9471a02e329167027e68bf4063192a937d83d8b6bac8b044",
      version = GoJsonnetVersion
