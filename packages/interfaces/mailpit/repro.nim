## mailpit -- a local SMTP sink with a web UI and an HTTP API for testing
## the email an application sends (github.com/axllent/mailpit).
##
## ## Realizations
##
## * Linux x86_64: upstream's release archive `mailpit-linux-amd64.tar.gz`
##   for 1.34.1, a static cgo-free build whose web UI is embedded in the
##   binary. The archive has no top-level directory: `mailpit`, `LICENSE`
##   and `README.md` sit at its root. Upstream publishes no checksum file for
##   its release assets, so the SHA-256 below was computed over the archive
##   downloaded from the GitHub release (2026-12-10).
##
## There is no from-source recipe yet. The binary embeds a web UI that
## upstream builds with npm (esbuild) into `server/ui/dist/` before
## `go build`, and the catalog's Go and npm build shapes cannot yet hand one
## build's output to the other. A Go build without that step succeeds but
## serves no UI.
##
## `mailpit version` checks GitHub for a newer release and exits non-zero
## when it cannot reach it; `mailpit version --no-release-check` does not.

import repro_project_dsl

const
  MailpitVersion = "1.34.1"

package mailpit:
  versions:
    "1.34.1":
      sourceRepository = "https://github.com/axllent/mailpit"

  provisioning:
    tarball url = "https://github.com/axllent/mailpit/releases/download/v" &
        MailpitVersion & "/mailpit-linux-amd64.tar.gz",
      sha256 = "018fb5d931f8d3725ea46839622fcb89ab2440a104186c7f410a74ada04895cc",
      archiveType = "tar.gz",
      executablePath = "mailpit",
      packageId = "mailpit@" & MailpitVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mailpit@" & MailpitVersion &
        ":linux-x86_64:sha256:018fb5d931f8d3725ea46839622fcb89ab2440a104186c7f410a74ada04895cc",
      version = MailpitVersion

  executable mailpit:
    discard
