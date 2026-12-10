## stylua -- StyLua, the opinionated Lua code formatter.
##
## The canonical identity of the package, with the realizations a Linux
## x86_64 desktop can use today: the pinned nixpkgs' `stylua`, and
## upstream's own release archive for 2.6.0. `packages/source/stylua`
## builds the same release from its crates.io crate.
##
## The Linux x86_64 archive is `stylua-linux-x86_64.zip`, the glibc build,
## with the single `stylua` executable at its root, so nothing is
## stripped. Its SHA-256 was computed over the archive downloaded from the
## GitHub release (2026-12-10); upstream publishes no checksum file. Other
## platforms are not pinned yet.
##
## The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  StyluaVersion = "2.6.0"
  StyluaBase = "https://github.com/JohnnyMorganz/StyLua/releases/download/v" &
    StyluaVersion & "/stylua-"

package stylua:
  provisioning:
    nixPackage "nixpkgs#stylua", executablePath = "bin/stylua",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = StyluaBase & "linux-x86_64.zip",
      sha256 = "a485f72bbfa22e4642e77a84b5edc2611a5cab7477b34e2e709dd8f78e919895",
      archiveType = "zip",
      executablePath = "stylua",
      packageId = "stylua@" & StyluaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:stylua@" & StyluaVersion &
        ":linux-x86_64:sha256:a485f72bbfa22e4642e77a84b5edc2611a5cab7477b34e2e709dd8f78e919895",
      version = StyluaVersion
