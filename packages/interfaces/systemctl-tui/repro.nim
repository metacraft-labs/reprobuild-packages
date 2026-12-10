## systemctl-tui -- a terminal UI for systemd services and their logs
## (rgwood/systemctl-tui).
##
## It browses system and user units, starts, stops, restarts, enables and
## edits them, and shows each unit's journal beside it. It talks to systemd
## over D-Bus itself, and runs `systemctl`, `journalctl`, `$EDITOR` and
## `$PAGER` from PATH for the actions that need them.
##
## ## Realizations
##
## * Nix: nixpkgs' `systemctl-tui` (0.4.0 at the catalog's shared nixpkgs
##   pin).
## * Linux x86_64: upstream's release archive for 0.8.0,
##   `systemctl-tui-x86_64-unknown-linux-musl.tar.gz`, which holds the static
##   `systemctl-tui` executable at its root, so nothing is stripped. Upstream
##   publishes no checksum file; the SHA-256 below was computed over the
##   archive downloaded from the GitHub release (2026-12-10). Upstream also
##   builds Linux aarch64, which is not pinned here.
## * From source: `packages/source/systemctl-tui` builds the same 0.8.0.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SystemctlTuiVersion = "0.8.0"
  SystemctlTuiBase =
    "https://github.com/rgwood/systemctl-tui/releases/download/v" &
    SystemctlTuiVersion & "/systemctl-tui-"

package `systemctl-tui`:
  provisioning:
    nixPackage "nixpkgs#systemctl-tui", executablePath = "bin/systemctl-tui",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SystemctlTuiBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "69e1236a9a5f742fa905338e252e883c8139253ed863aad28dde47446d0bb909",
      archiveType = "tar.gz",
      executablePath = "systemctl-tui",
      packageId = "systemctl-tui@" & SystemctlTuiVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:systemctl-tui@" & SystemctlTuiVersion &
        ":linux-x86_64:sha256:69e1236a9a5f742fa905338e252e883c8139253ed863aad28dde47446d0bb909",
      version = SystemctlTuiVersion

  executable `systemctl-tui`:
    discard
