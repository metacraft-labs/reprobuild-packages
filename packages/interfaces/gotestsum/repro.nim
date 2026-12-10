## gotestsum -- the `go test` runner with readable output and JUnit reports
## (gotestyourself/gotestsum).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command is
## `gotestsum`. It runs `go test -json`, so a Go toolchain has to be on `PATH`
## when it is used.
##
## Two realizations:
##
## * Nix: the nixpkgs attribute `gotestsum`, which installs `bin/gotestsum`.
##   The pinned nixpkgs carries 1.13.0.
## * Linux x86_64: upstream's release archive for 1.13.0,
##   `gotestsum_1.13.0_linux_amd64.tar.gz`, which holds the static, cgo-free
##   executable at its root, so nothing is stripped. Its SHA-256 is the one
##   upstream publishes in `gotestsum-1.13.0-checksums.txt` and matches the
##   bytes downloaded on 2026-12-10.
##
## The from-source recipe `packages/source/gotestsum` builds the same 1.13.0
## release.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GotestsumVersion* = "1.13.0"
  GotestsumLinuxAmd64Sha256* =
    "11ccddeaf708ef228889f9fe2f68291a75b27013ddfc3b18156e094f5f40e8ee"

package gotestsum:
  provisioning:
    nixPackage "nixpkgs#gotestsum", executablePath = "bin/gotestsum",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/gotestyourself/gotestsum/releases/download/v" &
        GotestsumVersion & "/gotestsum_" & GotestsumVersion & "_linux_amd64.tar.gz",
      sha256 = GotestsumLinuxAmd64Sha256,
      archiveType = "tar.gz",
      executablePath = "gotestsum",
      version = GotestsumVersion,
      packageId = "gotestsum@" & GotestsumVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gotestsum@" & GotestsumVersion &
        ":linux-x86_64:sha256:" & GotestsumLinuxAmd64Sha256
