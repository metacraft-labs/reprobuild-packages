## gocryptfs -- gocryptfs, an encrypted overlay filesystem written in Go
## (rfjakob/gocryptfs).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. nixpkgs
## carries it as the attribute `gocryptfs`.
##
## Version 2.7.0, the release `packages/source/gocryptfs` builds from source.
## Upstream publishes static Linux builds; this definition realizes the
## x86_64 one, `gocryptfs_v2.7.0_linux-static_amd64.tar.gz`. It holds
## `gocryptfs`, `gocryptfs-xray` and their two man pages at its root, so
## nothing is stripped. The binaries are pure Go (`CGO_ENABLED=0`,
## `without_openssl`) and statically linked.
##
## Upstream publishes no checksum file; it signs each asset. The SHA-256 below
## was computed over the archive downloaded on 2026-12-10, whose detached
## signature verifies against the gocryptfs signing key (primary key
## fingerprint FFF3 E014 44FE D7C3 16A3 545A 895F 5BC1 23A0 2740). The
## extracted `gocryptfs -version` reports `gocryptfs v2.7.0 without_openssl`.
##
## Mounting needs FUSE and, for an unprivileged user, `fusermount3` from fuse3
## on the host; `-init`, `-info` and `gocryptfs-xray` need neither.

import repro_project_dsl

const
  GocryptfsVersion = "2.7.0"
  GocryptfsBase = "https://github.com/rfjakob/gocryptfs/releases/download/v" &
    GocryptfsVersion & "/gocryptfs_v" & GocryptfsVersion & "_"

package gocryptfs:
  provisioning:
    tarball url = GocryptfsBase & "linux-static_amd64.tar.gz",
      sha256 = "3e2e2a5270921e01bfbb46ebc39b614d0146d6961a28de4ba9cc5d43534b8dcf",
      archiveType = "tar.gz",
      executablePath = "gocryptfs",
      packageId = "gocryptfs@" & GocryptfsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gocryptfs@" & GocryptfsVersion &
        ":linux-x86_64:sha256:3e2e2a5270921e01bfbb46ebc39b614d0146d6961a28de4ba9cc5d43534b8dcf",
      version = GocryptfsVersion
