## navi -- an interactive cheat-sheet runner for the shell
## (denisidoro/navi).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## contribution catalog (reprobuild-nix-packages) does not map the nixpkgs
## attribute `navi` to this name yet. `packages/source/navi` builds it from source.
##
## Upstream's own Linux x86_64 release archive for 2.24.0 is the static
## `x86_64-unknown-linux-musl` build, `navi-v2.24.0-x86_64-unknown-linux-musl.tar.gz`,
## with `./navi` at its root (a UPX-packed executable), so nothing is
## stripped. Upstream publishes no checksum file: the SHA-256 below was
## computed over the downloaded asset (2026-12-10). navi runs `fzf` as its
## finder at run time.

import repro_project_dsl

const
  NaviVersion = "2.24.0"
  NaviLinuxX8664Sha256 =
    "f334047479241f7c8b48d091f4e814dcc798a51a74dfd04ee63cbf67e8c921ba"

package navi:
  provisioning:
    tarball url = "https://github.com/denisidoro/navi/releases/download/v" &
        NaviVersion & "/navi-v" & NaviVersion &
        "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = NaviLinuxX8664Sha256,
      archiveType = "tar.gz",
      executablePath = "navi",
      version = NaviVersion,
      packageId = "navi@" & NaviVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:navi@" & NaviVersion &
        ":linux-x86_64:sha256:" & NaviLinuxX8664Sha256
