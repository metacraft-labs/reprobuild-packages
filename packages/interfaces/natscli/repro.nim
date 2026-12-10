## natscli -- the `nats` command-line client for NATS servers
## (github.com/nats-io/natscli): publish, subscribe, request, JetStream and
## key-value management, benchmarks.
##
## ## Realizations
##
## * From source: `packages/source/natscli` builds the same release.
## * Linux x86_64: upstream's release archive `nats-0.5.2-linux-amd64.zip`.
##   Upstream packs every platform as a ZIP, named after the command rather
##   than the repository. It holds a static `nats`, `LICENSE` and
##   `README.md` under `nats-0.5.2-linux-amd64/`, which
##   `stripComponents = 1` removes. Its SHA-256 is the one upstream's
##   `SHA256SUMS` for the release lists, and it matches the downloaded
##   archive (2026-12-10).
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  NatscliVersion = "0.5.2"
  NatscliBase = "https://github.com/nats-io/natscli/releases/download/v" &
    NatscliVersion & "/nats-" & NatscliVersion

package natscli:
  versions:
    "0.5.2":
      sourceRepository = "https://github.com/nats-io/natscli"

  provisioning:
    tarball url = NatscliBase & "-linux-amd64.zip",
      sha256 = "9dddf92072bba154c11a08165718fb6ee42af1f25ce4f1bb284d2fc141abcff2",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "nats",
      packageId = "natscli@" & NatscliVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:natscli@" & NatscliVersion &
        ":linux-x86_64:sha256:9dddf92072bba154c11a08165718fb6ee42af1f25ce4f1bb284d2fc141abcff2",
      version = NatscliVersion

  executable nats:
    discard
