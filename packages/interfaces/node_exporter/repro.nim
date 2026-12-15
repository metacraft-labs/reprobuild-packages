## node_exporter -- Prometheus' exporter for hardware and OS metrics
## exposed by *nix kernels (github.com/prometheus/node_exporter).
##
## ## Realizations
##
## * From source: `packages/source/node_exporter` builds the same release.
## * Linux x86_64: upstream's release archive
##   `node_exporter-1.13.1.linux-amd64.tar.gz`, a static, cgo-free build
##   that holds `node_exporter`, `LICENSE` and `NOTICE` under
##   `node_exporter-1.13.1.linux-amd64/`, which `stripComponents = 1`
##   removes. Its SHA-256 is the one upstream's `sha256sums.txt` for the
##   release lists, and it matches the downloaded archive (2026-12-10).
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  NodeExporterVersion = "1.13.1"
  NodeExporterBase =
    "https://github.com/prometheus/node_exporter/releases/download/v" &
      NodeExporterVersion & "/node_exporter-" & NodeExporterVersion

package node_exporter:
  versions:
    "1.13.1":
      sourceRepository = "https://github.com/prometheus/node_exporter"

  provisioning:
    tarball url = NodeExporterBase & ".linux-amd64.tar.gz",
      sha256 = "5c00c5234f1ee45900b25539a5a0ab82146a098c15c16a4ec3bc855b597a6477",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "node_exporter",
      packageId = "node_exporter@" & NodeExporterVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:node_exporter@" & NodeExporterVersion &
        ":linux-x86_64:sha256:5c00c5234f1ee45900b25539a5a0ab82146a098c15c16a4ec3bc855b597a6477",
      version = NodeExporterVersion

  executable node_exporter:
    discard
