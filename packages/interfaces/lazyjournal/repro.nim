## lazyjournal — a terminal UI for reading logs from journald, auditd, the
## file system, Docker and Podman containers, Compose stacks and Kubernetes
## pods (https://github.com/Lifailon/lazyjournal, MIT).
##
## The Nix realization is the pinned nixpkgs' `lazyjournal` (0.8.1 at the
## canonical pin). The Linux x86_64 realization is upstream's own static
## build of release 0.8.8, a bare executable with no archive around it: the
## slice is `archiveType = "raw"`, and the realize step renames the versioned
## download to `lazyjournal`. Upstream publishes no checksum file for the
## release; the SHA-256 below was computed over the downloaded file
## (2026-12-10). The binary was built by upstream's release workflow with Go
## 1.27.0 and `CGO_ENABLED=0`. Other platforms take the Nix realization.
##
## The program shells out to `journalctl`, `systemctl`, `docker`, `podman`,
## `kubectl`, `ssh` and other log sources it finds; each is optional, so none
## is a runtime dependency here.
##
## There is no from-source recipe yet: release 0.8.8's `go.mod` requires Go
## 1.27.0, newer than any Go the catalog provides.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  LazyjournalVersion = "0.8.8"
  LazyjournalBase =
    "https://github.com/Lifailon/lazyjournal/releases/download/" &
    LazyjournalVersion & "/lazyjournal-" & LazyjournalVersion & "-"

package lazyjournal:
  provisioning:
    nixPackage "nixpkgs#lazyjournal", executablePath = "bin/lazyjournal",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = LazyjournalBase & "linux-amd64",
      sha256 = "1b369a6359089c824137f68a5c8e2ab0222bad4d06950a5789593b67571d0f26",
      archiveType = "raw",
      executablePath = "lazyjournal",
      packageId = "lazyjournal@" & LazyjournalVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:lazyjournal@" & LazyjournalVersion &
        ":linux-x86_64:sha256:1b369a6359089c824137f68a5c8e2ab0222bad4d06950a5789593b67571d0f26",
      version = LazyjournalVersion

  executable lazyjournal:
    discard
