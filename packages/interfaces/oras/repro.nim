## oras -- the OCI Registry As Storage CLI (oras-project/oras): pushes,
## pulls, copies and attaches arbitrary artifacts (files, signatures,
## SBOMs) to and from OCI registries, and inspects manifests and
## referrers.
##
## ## Realizations
##
## * Linux x86_64: upstream's goreleaser archive for 1.4.0,
##   `oras_1.4.0_linux_amd64.tar.gz`, which holds the static `oras` and
##   `LICENSE` at its top level, with no wrapper directory.
## * Any host with Go: `packages/source/oras` builds the same release from
##   upstream's tag.
##
## Upstream publishes the same archive for other Linux, macOS, FreeBSD and
## Windows targets; only Linux x86_64 is pinned here.
##
## The SHA-256 below is upstream's: the `oras_1.4.0_linux_amd64.tar.gz` line
## of the release's `oras_1.4.0_checksums.txt`. The archive downloaded from
## the release matches it, and its detached signature
## (`oras_1.4.0_linux_amd64.tar.gz.asc`) verifies against the ORAS release
## signing key C6FC42F0DE84A345FAADB742F44418110791EF37 from the `KEYS`
## file in upstream's repository (2026-12-10).

import repro_project_dsl

const
  OrasVersion = "1.4.0"
  OrasBase = "https://github.com/oras-project/oras/releases/download/v" &
    OrasVersion & "/oras_" & OrasVersion & "_"

package oras:
  provisioning:
    tarball url = OrasBase & "linux_amd64.tar.gz",
      sha256 = "d8e1dce2fd8ce996f1d901845b688eb0cf505a6082897606f053825bb47935d1",
      archiveType = "tar.gz",
      executablePath = "oras",
      packageId = "oras@" & OrasVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:oras@" & OrasVersion &
        ":linux-x86_64:sha256:d8e1dce2fd8ce996f1d901845b688eb0cf505a6082897606f053825bb47935d1",
      version = OrasVersion
