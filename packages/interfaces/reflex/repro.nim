## reflex -- reflex (cespare/reflex), which runs a command when files that
## match a pattern change.
##
## The name is shared: Genivia's RE/flex scanner generator (nixpkgs and
## Homebrew `re-flex`) also installs a command named `reflex`. A profile that
## names `reflex` here means cespare's tool, as nixpkgs's `reflex` attribute
## does.
##
## ## Realizations
##
## Upstream's release archive for 0.3.2
## (https://github.com/cespare/reflex/releases/tag/v0.3.2) for Linux x86_64,
## `reflex_linux_amd64.tar.gz`. Its files are under `reflex_linux_amd64/`,
## which `stripComponents = 1` removes, leaving `reflex` (a static
## executable) and `LICENSE`. Only Linux x86_64 is pinned; upstream also
## builds Linux arm64 and macOS archives, and no Windows one.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is the one upstream publishes for this asset in
## `reflex_linux_amd64.tar.gz.sha256` (which names the file under a
## `release/` directory), and it matches the archive downloaded from the
## release (2026-12-10).
##
## `packages/source/reflex` builds the same version from upstream's tag
## archive.

import repro_project_dsl

const
  ReflexVersion = "0.3.2"
  ReflexBase = "https://github.com/cespare/reflex/releases/download/v" &
    ReflexVersion & "/reflex_"

package reflex:
  provisioning:
    tarball url = ReflexBase & "linux_amd64.tar.gz",
      sha256 = "3861092661ede05456c32496e8c48950099354cefb538fa15251f6475b8a417b",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "reflex",
      packageId = "reflex@" & ReflexVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:reflex@" & ReflexVersion &
        ":linux-x86_64:sha256:3861092661ede05456c32496e8c48950099354cefb538fa15251f6475b8a417b",
      version = ReflexVersion
