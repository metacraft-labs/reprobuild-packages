## valkey -- Valkey, the in-memory key-value store (the BSD-licensed
## continuation of Redis 7.2).
##
## The canonical identity of the server and its tools: `valkey-server`,
## `valkey-cli`, `valkey-benchmark`, `valkey-sentinel`, `valkey-check-rdb`
## and `valkey-check-aof`. Clients such as the catalog's `python-valkey`
## talk to the server over its RESP protocol; they do not need this package.
##
## Realizations:
##
## * Nix: nixpkgs' `valkey` attribute at the canonical pin.
## * Linux x86_64: upstream's own binary archive for Ubuntu 22.04
##   (`valkey-9.2.2-jammy-x86_64.tar.gz` on download.valkey.io). It holds
##   `bin/` and `share/LICENSE` under one top-level directory, which is
##   stripped. The binaries are dynamically linked: they need glibc 2.34 or
##   later, OpenSSL 3 (`libssl.so.3`, `libcrypto.so.3`) and
##   `libsystemd.so.0` from the host, which every current systemd-based
##   distribution provides.
##
## The SHA-256 of the archive is the one upstream publishes in the
## `.sha256` file beside it, and the bytes downloaded from
## download.valkey.io on 2026-12-10 hash to the same value. The archive
## was inspected, not run, in the cloud sandbox.
##
## There is no source recipe yet: upstream's source release is the GitHub
## tag archive (its digests are listed in valkey-io/valkey-hashes), which
## the sandbox this interface was written in could not download.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  ValkeyVersion = "9.2.2"
  ValkeyLinuxX86_64Sha256 =
    "b6c293fe97ca05fc189258ae5ebe8ff3efddfb68d4060305b2be024884ec7c73"

package valkey:
  provisioning:
    nixPackage "nixpkgs#valkey", executablePath = "bin/valkey-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://download.valkey.io/releases/valkey-" &
        ValkeyVersion & "-jammy-x86_64.tar.gz",
      sha256 = ValkeyLinuxX86_64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/valkey-server",
      version = ValkeyVersion,
      packageId = "valkey@" & ValkeyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:valkey@" & ValkeyVersion &
        ":linux-x86_64:sha256:" & ValkeyLinuxX86_64Sha256
