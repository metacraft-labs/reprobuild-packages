## cloudflared -- Cloudflare's tunnel client
## (https://github.com/cloudflare/cloudflared). It connects a local service
## to Cloudflare's network without opening an inbound port, and also
## proxies TCP, SSH and RDP through Cloudflare Access.
##
## ## Realizations
##
## Upstream's release asset for 2026.12.0
## (https://github.com/cloudflare/cloudflared/releases/tag/2026.12.0) for
## Linux x86_64, `cloudflared-linux-amd64`. It is a bare static executable
## with no archive around it, so the arm is `archiveType = "raw"` and the
## realize step renames the download to `cloudflared`.
##
## The SHA-256 below was computed over the downloaded file. It matches the
## checksum upstream's own updater publishes for this release and platform
## (https://update.argotunnel.com, 2026-12-10).
##
## Only the Linux x86_64 asset is pinned. Upstream also publishes macOS,
## Windows and other Linux CPU builds, and `.deb` and `.rpm` packages.
##
## There is no source recipe for this package yet. Upstream's go.mod has
## required Go 1.27 since 2026.10.1, and this catalog's `go` stops at 1.26.
##
## There is no Nix arm. The nixpkgs attribute is `cloudflared`, but the
## catalog's pinned nixpkgs revision carries 2025.11.1, so a Nix arm would
## realize another version under this one's name.

import repro_project_dsl

const
  CloudflaredVersion = "2026.12.0"
  CloudflaredBase = "https://github.com/cloudflare/cloudflared/releases/download/" &
    CloudflaredVersion & "/cloudflared-"

package cloudflared:
  provisioning:
    tarball url = CloudflaredBase & "linux-amd64",
      sha256 = "55a73f40dfac9bee4a3bde83d8e8ff9364ba35816c4921adca949dc4fb9ba3ef",
      archiveType = "raw",
      executablePath = "cloudflared",
      packageId = "cloudflared@" & CloudflaredVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cloudflared@" & CloudflaredVersion &
        ":linux-x86_64:sha256:55a73f40dfac9bee4a3bde83d8e8ff9364ba35816c4921adca949dc4fb9ba3ef",
      version = CloudflaredVersion
