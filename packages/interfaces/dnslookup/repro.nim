## dnslookup -- a command-line DNS client that speaks plain DNS and the
## encrypted transports: DNS-over-HTTPS (HTTP/2 and HTTP/3), DNS-over-TLS,
## DNS-over-QUIC and DNSCrypt (ameshkov/dnslookup).
##
## Version 1.12.0, the latest upstream release. The pinned nixpkgs carries
## 1.11.1, one release behind the archives below, so its realization reports
## the older version (and, unstamped, as `dnslookup master`). The from-source
## recipe `packages/source/dnslookup` builds 1.12.0.
##
## The release assets are upstream's own, from its Makefile's `release`
## target: a `tar.gz` per Unix platform and a `zip` for Windows, each holding
## one `<os>-<arch>/` directory with the executable beside the licence and
## readme, so one component is stripped. The binaries are static, cgo-free
## builds stamped `v1.12.0`. Upstream publishes no checksum file, so each
## SHA-256 below was computed over the bytes downloaded from the release
## (2026-12-10). The Linux x86_64 and aarch64 digests also match the AUR
## `dnslookup-bin` package, and the Windows one matches Scoop's main bucket.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DnslookupInterfaceVersion = "1.12.0"
  DnslookupReleaseBase =
    "https://github.com/ameshkov/dnslookup/releases/download/v" &
    DnslookupInterfaceVersion & "/dnslookup-"

package dnslookup:
  provisioning:
    nixPackage "nixpkgs#dnslookup", executablePath = "bin/dnslookup",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DnslookupReleaseBase & "linux-amd64-v" &
        DnslookupInterfaceVersion & ".tar.gz",
      sha256 = "bedcf2a10777cd51d1b07a470e8573c4468497ef765d894bef445e0af61d2f07",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnslookup",
      version = DnslookupInterfaceVersion,
      packageId = "dnslookup@" & DnslookupInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dnslookup@" & DnslookupInterfaceVersion &
        ":linux-x86_64:sha256:bedcf2a10777cd51d1b07a470e8573c4468497ef765d894bef445e0af61d2f07"

    tarball url = DnslookupReleaseBase & "linux-arm64-v" &
        DnslookupInterfaceVersion & ".tar.gz",
      sha256 = "bba37c4a370d7d21234f430559e4987bc45f0a178d4b8b7c6b1809f763250702",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnslookup",
      version = DnslookupInterfaceVersion,
      packageId = "dnslookup@" & DnslookupInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dnslookup@" & DnslookupInterfaceVersion &
        ":linux-aarch64:sha256:bba37c4a370d7d21234f430559e4987bc45f0a178d4b8b7c6b1809f763250702"

    tarball url = DnslookupReleaseBase & "darwin-amd64-v" &
        DnslookupInterfaceVersion & ".tar.gz",
      sha256 = "88eacf1d253bb754e984a76cce836b8df461e7edd24395c97aaaa5c525b5f908",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnslookup",
      version = DnslookupInterfaceVersion,
      packageId = "dnslookup@" & DnslookupInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:dnslookup@" & DnslookupInterfaceVersion &
        ":macos-x86_64:sha256:88eacf1d253bb754e984a76cce836b8df461e7edd24395c97aaaa5c525b5f908"

    tarball url = DnslookupReleaseBase & "darwin-arm64-v" &
        DnslookupInterfaceVersion & ".tar.gz",
      sha256 = "209dc70ab33800c1986945c890e7342fe06e5c9a284524e11e0d02cb3c51fcdd",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnslookup",
      version = DnslookupInterfaceVersion,
      packageId = "dnslookup@" & DnslookupInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:dnslookup@" & DnslookupInterfaceVersion &
        ":macos-aarch64:sha256:209dc70ab33800c1986945c890e7342fe06e5c9a284524e11e0d02cb3c51fcdd"

    tarball url = DnslookupReleaseBase & "windows-amd64-v" &
        DnslookupInterfaceVersion & ".zip",
      sha256 = "eed786e7dd4e7b9b89913ed1c4eb8b62304d895fe8e0ffa6b9eb5f7aa4972593",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "dnslookup.exe",
      version = DnslookupInterfaceVersion,
      packageId = "dnslookup@" & DnslookupInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:dnslookup@" & DnslookupInterfaceVersion &
        ":windows-x86_64:sha256:eed786e7dd4e7b9b89913ed1c4eb8b62304d895fe8e0ffa6b9eb5f7aa4972593"
