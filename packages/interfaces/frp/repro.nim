## frp -- a fast reverse proxy that exposes a service behind NAT or a
## firewall (https://github.com/fatedier/frp). The package carries two
## commands: `frpc`, the client next to the service, and `frps`, the server
## on the public host.
##
## ## Realizations
##
## Upstream's release archive for 0.72.0
## (https://github.com/fatedier/frp/releases/tag/v0.72.0) for Linux x86_64,
## `frp_0.72.0_linux_amd64.tar.gz`. It holds `frpc`, `frps`, `LICENSE`,
## `frpc.toml` and `frps.toml` under `frp_0.72.0_linux_amd64/`, which
## `stripComponents = 1` removes. Both binaries are static Go builds.
## `frpc` is the arm's executable and `frps` is declared with
## `extraExecutable`, so both reach the profile.
##
## The SHA-256 below was computed over the archive downloaded from the
## GitHub release. It matches the `frp_sha256_checksums.txt` upstream
## publishes beside it (2026-12-10).
##
## Only the Linux x86_64 archive is pinned. Upstream also publishes macOS,
## Windows, FreeBSD and other Linux CPU archives for this release.
##
## There is no Nix arm. The nixpkgs attribute is `frp`, but the catalog's
## pinned nixpkgs revision carries 0.65.0, so a Nix arm would realize
## another version under this one's name.

import repro_project_dsl

const
  FrpVersion = "0.72.0"
  FrpBase = "https://github.com/fatedier/frp/releases/download/v" &
    FrpVersion & "/frp_" & FrpVersion

package frp:
  provisioning:
    tarball url = FrpBase & "_linux_amd64.tar.gz",
      sha256 = "daf719b32ca2778770bb92955e231a07414d754378b9af328aa2642862479804",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "frpc",
      extraExecutable = "frps",
      packageId = "frp@" & FrpVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:frp@" & FrpVersion &
        ":linux-x86_64:sha256:daf719b32ca2778770bb92955e231a07414d754378b9af328aa2642862479804",
      version = FrpVersion
