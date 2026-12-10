## glow -- renders Markdown in the terminal (charmbracelet/glow).
##
## Version 3.1.0, upstream's latest release (2026-12-01). Two realizations:
##
## * Nix: the `glow` attribute of the catalog's shared nixpkgs pin.
## * Linux x86_64: upstream's `glow_3.1.0_Linux_x86_64.tar.gz`, a statically
##   linked (CGO_ENABLED=0) Go binary. The archive wraps its files in one
##   `glow_3.1.0_Linux_x86_64/` directory beside the completions and man
##   page, so one component is stripped.
##
## Digest source: upstream's `checksums.txt` for the release; the SHA-256
## computed over the downloaded archive (2026-12-10) matches it. The binary
## was run and reported `glow version 3.1.0 (6ede681)`.
##
## The from-source recipe is `packages/source/glow`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GlowVersion = "3.1.0"
  GlowBase = "https://github.com/charmbracelet/glow/releases/download/v" &
    GlowVersion & "/glow_" & GlowVersion & "_"

package glow:
  provisioning:
    nixPackage "nixpkgs#glow", executablePath = "bin/glow",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GlowBase & "Linux_x86_64.tar.gz",
      sha256 = "cd7d25a9dda31e658b543b22628838f84fb4752d531ddbef882c3ef8133096d7",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "glow",
      packageId = "glow@" & GlowVersion,
      version = GlowVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:glow@" & GlowVersion &
        ":linux-x86_64:sha256:cd7d25a9dda31e658b543b22628838f84fb4752d531ddbef882c3ef8133096d7"
