## wstunnel -- tunnels TCP, UDP and SOCKS5 traffic over WebSocket or HTTP/2
## (https://github.com/erebe/wstunnel). One `wstunnel` command runs both the
## client and the server.
##
## ## Realizations
##
## Upstream's release archive for 11.1.0
## (https://github.com/erebe/wstunnel/releases/tag/v11.1.0) for Linux
## x86_64, `wstunnel_11.1.0_linux_amd64.tar.gz`. It holds `wstunnel`,
## `LICENSE` and `README.md` at the archive root, so there is no component
## to strip. The binary is a static-pie musl build. The archive stores
## `wstunnel` with mode 0644, not 0755.
##
## The SHA-256 below was computed over the archive downloaded from the
## GitHub release. It matches the `checksums.txt` upstream publishes beside
## it (2026-12-10).
##
## Only the Linux x86_64 archive is pinned. Upstream also publishes macOS,
## Windows, FreeBSD, Android and other Linux CPU archives for this release.
##
## There is no Nix arm. The nixpkgs attribute is `wstunnel`, but the
## catalog's pinned nixpkgs revision carries 10.5.1, so a Nix arm would
## realize another version under this one's name.
##
## `packages/source/wstunnel` builds the same 11.1.0 from source.

import repro_project_dsl

const
  WstunnelVersion = "11.1.0"
  WstunnelBase = "https://github.com/erebe/wstunnel/releases/download/v" &
    WstunnelVersion & "/wstunnel_" & WstunnelVersion

package wstunnel:
  provisioning:
    tarball url = WstunnelBase & "_linux_amd64.tar.gz",
      sha256 = "512edf4e7bb64fc133522220123514868fae75b5bae4124b53e396787276aa23",
      archiveType = "tar.gz",
      executablePath = "wstunnel",
      packageId = "wstunnel@" & WstunnelVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:wstunnel@" & WstunnelVersion &
        ":linux-x86_64:sha256:512edf4e7bb64fc133522220123514868fae75b5bae4124b53e396787276aa23",
      version = WstunnelVersion
