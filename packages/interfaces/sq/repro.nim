## sq -- queries files and databases with one jq-style language or native
## SQL, keeps named sources, joins across them and writes tables, CSV, JSON,
## Excel and more (https://sq.io, https://github.com/neilotoole/sq).
##
## ## Realizations
##
## * Upstream's release archive for Linux x86_64, version 0.56.1,
##   `sq-0.56.1-linux-amd64.tar.gz`. It holds the `sq` executable at its
##   root beside the changelog, license, README, shell completions, the man
##   page and an agent skill, so nothing is stripped. The executable is
##   linked statically and includes DuckDB. The SHA-256 below is the one
##   upstream publishes in the release's `checksums.txt`, and it matches the
##   archive downloaded from the GitHub release (2026-12-10).
## * Nixpkgs, at the catalog's pinned revision, which carries sq 0.48.5, so
##   that arm declares 0.48.5.
## * `packages/source/sq` builds 0.51.0, the newest release that builds from
##   source with the catalog's Go and without prebuilt libraries; its header
##   says why.
##
## Every arm declares its version, because the engine offers an arm without
## one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SqReleaseVersion* = "0.56.1"
  SqNixpkgsVersion* = "0.48.5"
    ## The version the pinned nixpkgs revision carries.
  SqLinuxX64Sha256* =
    "3a4fbb5fe20011ff2650b8915e98def62600bd3229cb50514948cfdb48ebb8e0"

package sq:
  provisioning:
    nixPackage "nixpkgs#sq", executablePath = "bin/sq",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash,
      version = SqNixpkgsVersion

    tarball url = "https://github.com/neilotoole/sq/releases/download/v" &
        SqReleaseVersion & "/sq-" & SqReleaseVersion & "-linux-amd64.tar.gz",
      sha256 = SqLinuxX64Sha256,
      archiveType = "tar.gz",
      executablePath = "sq",
      packageId = "sq@" & SqReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sq@" & SqReleaseVersion &
        ":linux-x86_64:sha256:" & SqLinuxX64Sha256,
      version = SqReleaseVersion
