## octosql -- a SQL query engine that joins, aggregates and transforms data
## across CSV, JSON, Parquet and line-oriented files and, through plugins,
## databases (https://github.com/cube2222/octosql).
##
## ## Realizations
##
## * Upstream's release archive for Linux x86_64, version 0.13.0,
##   `octosql_0.13.0_linux_amd64.tar.gz`. It holds the static `octosql`
##   executable at its root beside the license and README, so nothing is
##   stripped. The SHA-256 below is the one upstream publishes in
##   `octosql_0.13.0_checksums.txt` for that release, and it matches the
##   archive downloaded from the GitHub release (2026-12-10).
## * Nixpkgs, at the catalog's pinned revision, which carries the same
##   0.13.0.
## * `packages/source/octosql` builds 0.13.0 from upstream's tag archive.
##
## octosql sends usage telemetry unless `OCTOSQL_NO_TELEMETRY=1` is set, and
## its first run prints a notice about it on standard output. Database
## plugins are downloaded by `octosql plugin install` at run time; no
## realization here provides them.
##
## Every arm declares its version, because the engine offers an arm without
## one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  OctosqlReleaseVersion* = "0.13.0"
  OctosqlBase = "https://github.com/cube2222/octosql/releases/download/v" &
    OctosqlReleaseVersion & "/octosql_" & OctosqlReleaseVersion & "_"
  OctosqlLinuxX64Sha256* =
    "49963463c2dc515bedd7e9d77e0e75a394532102ce878caa097250a8260aa815"

package octosql:
  provisioning:
    nixPackage "nixpkgs#octosql", executablePath = "bin/octosql",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash,
      version = OctosqlReleaseVersion

    tarball url = OctosqlBase & "linux_amd64.tar.gz",
      sha256 = OctosqlLinuxX64Sha256,
      archiveType = "tar.gz",
      executablePath = "octosql",
      packageId = "octosql@" & OctosqlReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:octosql@" & OctosqlReleaseVersion &
        ":linux-x86_64:sha256:" & OctosqlLinuxX64Sha256,
      version = OctosqlReleaseVersion
