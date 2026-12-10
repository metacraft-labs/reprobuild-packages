## trdsql -- runs SQL against CSV, LTSV, JSON, YAML and TBLN files and
## standard input, and writes the result in those formats, as tables or as
## Markdown (https://github.com/noborus/trdsql).
##
## ## Realizations
##
## * Upstream's release archive for Linux x86_64, version 1.2.3. Upstream
##   publishes two: `trdsql_v1.2.3_linux_amd64.zip`, built with glibc 2.38
##   symbol versions, and `trdsql_v1.2.3_linux_old_amd64.zip`, built with zig
##   against glibc 2.18 headers so that it needs no glibc symbol newer than
##   2.14. The second is pinned, because the first does not start on hosts
##   with an older glibc such as Debian 12. Both hold
##   `trdsql_v1.2.3_linux_amd64/trdsql` beside the license, the README and a
##   sample configuration, which `stripComponents = 1` flattens. Upstream
##   publishes no checksum file; the SHA-256 below was computed over the
##   archive downloaded from the GitHub release (2026-12-10).
## * Nixpkgs, at the catalog's pinned revision, which carries trdsql 1.1.0,
##   so that arm declares 1.1.0.
## * `packages/source/trdsql` builds 1.2.3 from upstream's tag archive.
##
## Every arm declares its version, because the engine offers an arm without
## one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TrdsqlReleaseVersion* = "1.2.3"
  TrdsqlNixpkgsVersion* = "1.1.0"
    ## The version the pinned nixpkgs revision carries.
  TrdsqlBase = "https://github.com/noborus/trdsql/releases/download/v" &
    TrdsqlReleaseVersion & "/trdsql_v" & TrdsqlReleaseVersion & "_"
  TrdsqlLinuxX64Sha256* =
    "d2a8b65129d9a33ca5f83967e43eb07ebaa6a54f9f3db31622686d2b347228bd"

package trdsql:
  provisioning:
    nixPackage "nixpkgs#trdsql", executablePath = "bin/trdsql",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash,
      version = TrdsqlNixpkgsVersion

    tarball url = TrdsqlBase & "linux_old_amd64.zip",
      sha256 = TrdsqlLinuxX64Sha256,
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "trdsql",
      packageId = "trdsql@" & TrdsqlReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:trdsql@" & TrdsqlReleaseVersion &
        ":linux-x86_64:sha256:" & TrdsqlLinuxX64Sha256,
      version = TrdsqlReleaseVersion
