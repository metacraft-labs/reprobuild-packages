## nats-server -- the NATS message broker (publish/subscribe, request/reply
## and JetStream persistence), github.com/nats-io/nats-server.
##
## ## Realizations
##
## * From source: `packages/source/nats-server` builds the same release.
## * Linux x86_64: upstream's release archive
##   `nats-server-v2.15.3-linux-amd64.tar.gz`, a static, cgo-free build that
##   holds `nats-server`, `LICENSE` and `README.md` under
##   `nats-server-v2.15.3-linux-amd64/`, which `stripComponents = 1`
##   removes. Its SHA-256 is the one upstream's `SHA256SUMS` for the
##   release lists, and it matches the downloaded archive (2026-12-10).
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  NatsServerVersion = "2.15.3"
  NatsServerBase = "https://github.com/nats-io/nats-server/releases/download/v" &
    NatsServerVersion & "/nats-server-v" & NatsServerVersion

package `nats-server`:
  versions:
    "2.15.3":
      sourceRepository = "https://github.com/nats-io/nats-server"

  provisioning:
    tarball url = NatsServerBase & "-linux-amd64.tar.gz",
      sha256 = "32e18c1e78d7ef4f86e483070eef3abb2647c3d4d67e29668077c7ad81da0797",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "nats-server",
      packageId = "nats-server@" & NatsServerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nats-server@" & NatsServerVersion &
        ":linux-x86_64:sha256:32e18c1e78d7ef4f86e483070eef3abb2647c3d4d67e29668077c7ad81da0797",
      version = NatsServerVersion

  executable `nats-server`:
    discard
