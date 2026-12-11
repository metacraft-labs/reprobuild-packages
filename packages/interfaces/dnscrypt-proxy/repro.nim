## dnscrypt-proxy -- the DNSCrypt, DNS-over-HTTPS and Oblivious DoH client
## proxy (DNSCrypt/dnscrypt-proxy).
##
## The canonical identity of the package. No source recipe yet: the
## GitHub tag archive of the release could not be downloaded where this
## identity was written, and 2.1.21's `go.mod` needs Go 1.27, newer than
## the catalog's Go.
##
## Realizations:
##
## * nixpkgs' `dnscrypt-proxy` at the pinned nixpkgs (2.1.14 there),
##   `bin/dnscrypt-proxy`.
## * Upstream's Linux release archives for 2.1.21, the current release:
##   `dnscrypt-proxy-linux_<arch>-2.1.21.tar.gz`, each holding one
##   `linux-<arch>/` directory with the statically linked `dnscrypt-proxy`,
##   the licence and the example configuration files; one component is
##   stripped. Upstream publishes no checksums, only minisign signatures:
##   each SHA-256 below was computed over an archive downloaded on
##   2026-12-10 whose signature verified against the project's published
##   minisign key. Upstream also publishes macOS and Windows archives, which
##   are not pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DnscryptProxyVersion = "2.1.21"
  DnscryptProxyBase =
    "https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/" &
      DnscryptProxyVersion & "/dnscrypt-proxy-"

package `dnscrypt-proxy`:
  provisioning:
    nixPackage "nixpkgs#dnscrypt-proxy", executablePath = "bin/dnscrypt-proxy",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DnscryptProxyBase & "linux_x86_64-" & DnscryptProxyVersion &
        ".tar.gz",
      sha256 = "22561e748066de5a4a6fc383d7a6bb0826c895b50afe34077a5784eee5e238c0",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnscrypt-proxy",
      packageId = "dnscrypt-proxy@" & DnscryptProxyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dnscrypt-proxy@" & DnscryptProxyVersion &
        ":linux-x86_64:sha256:22561e748066de5a4a6fc383d7a6bb0826c895b50afe34077a5784eee5e238c0"

    tarball url = DnscryptProxyBase & "linux_arm64-" & DnscryptProxyVersion &
        ".tar.gz",
      sha256 = "233f5a2ca420af0721ae103f25d6d6b5b7eb2349c043d4396f8579002661c976",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "dnscrypt-proxy",
      packageId = "dnscrypt-proxy@" & DnscryptProxyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dnscrypt-proxy@" & DnscryptProxyVersion &
        ":linux-aarch64:sha256:233f5a2ca420af0721ae103f25d6d6b5b7eb2349c043d4396f8579002661c976"
