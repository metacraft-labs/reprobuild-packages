## golangci-lint -- the Go linters aggregator (golangci/golangci-lint).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command is
## `golangci-lint`. `golangci-lint run` loads packages through `go list`, so a
## Go toolchain has to be on `PATH` when it is used; `--version` needs none.
##
## Two realizations:
##
## * Nix: the nixpkgs attribute `golangci-lint`, which installs
##   `bin/golangci-lint`. The pinned nixpkgs carries 2.7.2.
## * Linux x86_64: upstream's release archive for 2.16.0,
##   `golangci-lint-2.16.0-linux-amd64.tar.gz`, which wraps the static,
##   cgo-free executable in a `golangci-lint-2.16.0-linux-amd64/` directory,
##   so one component is stripped. Its SHA-256 is the one upstream publishes
##   in `golangci-lint-2.16.0-checksums.txt` and matches the bytes downloaded
##   on 2026-12-10, whose executable printed
##   `golangci-lint has version 2.16.0 built with go1.27.4 from 4142a21e on
##   2026-12-09T12:11:09Z`.
##
## The from-source recipe `packages/source/golangci-lint` builds the same
## 2.16.0 release.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GolangciLintVersion* = "2.16.0"
  GolangciLintLinuxAmd64Sha256* =
    "9bb2f6f4a1d527a30f4dbf185efcb6435e86578f3bef62eb0a476467ca15e758"

package `golangci-lint`:
  provisioning:
    nixPackage "nixpkgs#golangci-lint", executablePath = "bin/golangci-lint",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/golangci/golangci-lint/releases/download/v" &
        GolangciLintVersion & "/golangci-lint-" & GolangciLintVersion &
        "-linux-amd64.tar.gz",
      sha256 = GolangciLintLinuxAmd64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "golangci-lint",
      version = GolangciLintVersion,
      packageId = "golangci-lint@" & GolangciLintVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:golangci-lint@" & GolangciLintVersion &
        ":linux-x86_64:sha256:" & GolangciLintLinuxAmd64Sha256
