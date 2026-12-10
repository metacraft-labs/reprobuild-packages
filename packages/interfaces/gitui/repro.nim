## gitui -- a fast terminal user interface for git.
##
## The canonical identity of the package, with upstream's Linux x86_64
## release archive as a realization. `packages/source/gitui` builds the same
## version from source.
##
## `gitui-linux-x86_64.tar.gz` of the 0.28.1 release holds `./gitui` at its
## root, a static-pie executable with no shared-library dependencies.
## Upstream publishes no checksum file; the SHA-256 was computed over the
## asset downloaded on 2026-12-10, whose executable reports `gitui 0.28.1`.

import repro_project_dsl

const
  GituiVersion = "0.28.1"
  GituiBase = "https://github.com/gitui-org/gitui/releases/download/v" &
    GituiVersion & "/gitui-"

package gitui:
  provisioning:
    tarball url = GituiBase & "linux-x86_64.tar.gz",
      sha256 = "f6149b9ae203397158b0c89c13cfde718e7121d3d3cd2ebc597f93d6628d9b5b",
      archiveType = "tar.gz",
      executablePath = "gitui",
      packageId = "gitui@" & GituiVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gitui@" & GituiVersion &
        ":linux-x86_64:sha256:f6149b9ae203397158b0c89c13cfde718e7121d3d3cd2ebc597f93d6628d9b5b"
