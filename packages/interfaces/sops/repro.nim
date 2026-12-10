## sops -- SOPS, the editor of encrypted configuration files (getsops/sops).
##
## SOPS encrypts the values of YAML, JSON, ENV, INI and binary files with
## age, PGP or a cloud KMS key, leaving the structure readable.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The one
## realization declared here is upstream's own Linux x86_64 release binary;
## on every other platform a profile naming it is realized from the host
## (PATH) or reported missing. The Nix contribution catalog
## (reprobuild-nix-packages) maps the nixpkgs attribute `sops` to this name.
##
## Version 3.13.3. Upstream publishes bare executables with no archive
## around them, so the slice is `archiveType = "raw"` and realize renames
## the download to `sops`. The SHA-256 below is upstream's own, from
## `sops-v3.13.3.checksums.txt` in the same release, and matches the bytes
## downloaded on 2026-12-10. The executable is static (`CGO_ENABLED=0`).
##
## There is no from-source recipe for this package yet: upstream publishes
## no source archive among its release assets, only the tag archive.

import repro_project_dsl

const
  SopsVersion = "3.13.3"
  SopsBase = "https://github.com/getsops/sops/releases/download/v" &
    SopsVersion & "/sops-v" & SopsVersion & "."

package sops:
  provisioning:
    tarball url = SopsBase & "linux.amd64",
      sha256 = "e5bec3346a873ae91d871550f3e698c1aad962aff462a080e40f25fde17fef6b",
      archiveType = "raw",
      executablePath = "sops",
      packageId = "sops@" & SopsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sops@" & SopsVersion &
        ":linux-x86_64:sha256:e5bec3346a873ae91d871550f3e698c1aad962aff462a080e40f25fde17fef6b"
