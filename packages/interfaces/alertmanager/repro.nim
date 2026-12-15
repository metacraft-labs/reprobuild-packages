## alertmanager -- the Prometheus Alertmanager, which deduplicates, groups,
## silences and routes alerts to receivers, with `amtool`, its command-line
## tool for checking configurations and managing silences and alerts
## (github.com/prometheus/alertmanager).
##
## ## Realizations
##
## * Linux x86_64: upstream's release archive
##   `alertmanager-0.35.1.linux-amd64.tar.gz`, static, cgo-free builds of
##   `alertmanager` (the server, with the web UI embedded) and `amtool`,
##   plus `LICENSE`, `NOTICE` and a sample `alertmanager.yml`, under
##   `alertmanager-0.35.1.linux-amd64/`, which `stripComponents = 1`
##   removes. Its SHA-256 is the one upstream's `sha256sums.txt` for the
##   release lists, and it matches the downloaded archive (2026-12-10).
##
## There is no from-source recipe yet. Since 0.32.0 the compiled web UI is
## no longer in the repository, and the server embeds it unconditionally
## (`//go:embed app/dist` in `ui/web.go`), so a tree without `ui/app/dist`
## does not compile. Upstream ships the compiled UI as a second release
## archive, `alertmanager-web-ui-0.35.1.tar.gz`, which can be unpacked into
## `ui/app/` before building; building the UI from source instead needs npm
## and Elm.
## The catalog's Go constructor takes one source archive, and its Go and
## npm build shapes cannot yet hand one build's output to the other. The
## newest release with the UI committed is 0.31.1, which upstream no
## longer maintains.
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  AlertmanagerVersion = "0.35.1"
  AlertmanagerBase =
    "https://github.com/prometheus/alertmanager/releases/download/v" &
      AlertmanagerVersion & "/alertmanager-" & AlertmanagerVersion

package alertmanager:
  versions:
    "0.35.1":
      sourceRepository = "https://github.com/prometheus/alertmanager"

  provisioning:
    tarball url = AlertmanagerBase & ".linux-amd64.tar.gz",
      sha256 = "626bb9ae4486e14044705a6d6a0394f2ad8e3bf40df918f18f15b3d3775aa069",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "alertmanager",
      extraExecutable = "amtool",
      packageId = "alertmanager@" & AlertmanagerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:alertmanager@" & AlertmanagerVersion &
        ":linux-x86_64:sha256:626bb9ae4486e14044705a6d6a0394f2ad8e3bf40df918f18f15b3d3775aa069",
      version = AlertmanagerVersion

  executable alertmanager:
    discard

  executable amtool:
    discard
