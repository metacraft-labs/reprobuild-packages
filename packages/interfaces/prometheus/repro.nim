## prometheus -- the Prometheus monitoring server and time-series database,
## with `promtool`, its command-line tool for checking configurations and
## rules, querying a server and unit-testing alerting rules
## (github.com/prometheus/prometheus).
##
## ## Realizations
##
## * Linux x86_64: upstream's release archive
##   `prometheus-3.16.0.linux-amd64.tar.gz`, static, cgo-free builds of
##   `prometheus` (the server, with the web UI embedded) and `promtool`,
##   plus `LICENSE`, `NOTICE` and a sample `prometheus.yml`, under
##   `prometheus-3.16.0.linux-amd64/`, which `stripComponents = 1` removes.
##   Its SHA-256 is the one upstream's `sha256sums.txt` for the release
##   lists, and it matches the downloaded archive (2026-12-10).
##
## There is no from-source recipe yet, for two reasons:
##
## * Since 3.10.0 the tree has a `go.work` at its root, which joins the
##   main module with the modules of its compliance tests, examples and
##   tools. Go then builds in workspace mode, which refuses the `-mod=mod`
##   that the catalog's Go constructor passes for its offline build. The
##   build needs `GOWORK=off`, which the constructor does not set. The
##   newest release without a `go.work` is 3.9.1, which upstream no longer
##   maintains; the 3.13 long-term-support line has one too.
## * Upstream's server binary embeds the web UI (`-tags builtinassets`),
##   which needs a generated `web/ui/embed.go` over the UI's compiled assets:
##   pnpm-built, or upstream's prebuilt `prometheus-web-ui-3.16.0.tar.gz`.
##   The Go constructor takes one source archive and no generation step.
##   Without the tag the server builds, but serves its UI from a
##   `web/ui/static` directory on disk, which an installed binary does not
##   have.
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  PrometheusVersion = "3.16.0"
  PrometheusBase =
    "https://github.com/prometheus/prometheus/releases/download/v" &
      PrometheusVersion & "/prometheus-" & PrometheusVersion

package prometheus:
  versions:
    "3.16.0":
      sourceRepository = "https://github.com/prometheus/prometheus"

  provisioning:
    tarball url = PrometheusBase & ".linux-amd64.tar.gz",
      sha256 = "68727009472a2c02e1ff7f062fd5b3e637285bffc8fc2d340c76fb449d6e0f34",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "prometheus",
      extraExecutable = "promtool",
      packageId = "prometheus@" & PrometheusVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:prometheus@" & PrometheusVersion &
        ":linux-x86_64:sha256:68727009472a2c02e1ff7f062fd5b3e637285bffc8fc2d340c76fb449d6e0f34",
      version = PrometheusVersion

  executable prometheus:
    discard

  executable promtool:
    discard
