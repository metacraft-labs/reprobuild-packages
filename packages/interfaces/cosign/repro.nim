## cosign -- Cosign, the signer and verifier of container images and other
## artifacts (sigstore/cosign).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The one
## realization declared here is upstream's own Linux x86_64 release binary;
## on every other platform a profile naming it is realized from the host
## (PATH) or reported missing. The Nix contribution catalog
## (reprobuild-nix-packages) maps the nixpkgs attribute `cosign` to this name.
##
## Version 3.1.6. Upstream publishes bare executables with no archive around
## them, so the slice is `archiveType = "raw"` and realize renames the
## download to `cosign`. The asset is the plain `cosign-linux-amd64`, not
## the `-pivkey-pkcs11key-` variant, which links the PKCS#11 hardware-key
## support through cgo. The SHA-256 below is upstream's own, from
## `cosign_checksums.txt` in the same release, and matches the bytes
## downloaded on 2026-12-10.
##
## There is no from-source recipe for this package yet: upstream publishes
## no source archive among its release assets, only the tag archive.

import repro_project_dsl

const
  CosignVersion = "3.1.6"
  CosignBase = "https://github.com/sigstore/cosign/releases/download/v" &
    CosignVersion & "/cosign-"

package cosign:
  provisioning:
    tarball url = CosignBase & "linux-amd64",
      sha256 = "318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6",
      archiveType = "raw",
      executablePath = "cosign",
      packageId = "cosign@" & CosignVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cosign@" & CosignVersion &
        ":linux-x86_64:sha256:318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6"
