## trivy -- Trivy, the vulnerability and misconfiguration scanner for
## container images, file systems and repositories (aquasecurity/trivy).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The one
## realization declared here is upstream's own Linux x86_64 release archive;
## on every other platform a profile naming it is realized from the host
## (PATH) or reported missing. The Nix contribution catalog
## (reprobuild-nix-packages) maps the nixpkgs attribute `trivy` to this name.
##
## Version 0.77.0. `trivy_0.77.0_Linux-64bit.tar.gz` holds the `trivy`
## executable at its root beside `LICENSE`, `README.md` and the report
## templates under `contrib/`, so nothing is stripped. The SHA-256 below is
## upstream's own, from `trivy_0.77.0_checksums.txt` in the same release,
## and matches the bytes downloaded on 2026-12-10.
##
## Trivy downloads its vulnerability database at run time (into its cache
## directory) unless `--skip-db-update` is given with a database already
## there; the package provides the scanner, not the database.
##
## There is no from-source recipe for this package yet: upstream publishes
## no source archive among its release assets, only the tag archive.

import repro_project_dsl

const
  TrivyVersion = "0.77.0"
  TrivyBase = "https://github.com/aquasecurity/trivy/releases/download/v" &
    TrivyVersion & "/trivy_" & TrivyVersion & "_"

package trivy:
  provisioning:
    tarball url = TrivyBase & "Linux-64bit.tar.gz",
      sha256 = "c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6",
      archiveType = "tar.gz",
      executablePath = "trivy",
      packageId = "trivy@" & TrivyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:trivy@" & TrivyVersion &
        ":linux-x86_64:sha256:c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6"
