## k6 -- Grafana's load-testing tool, with test scripts written in
## JavaScript (github.com/grafana/k6).
##
## ## Realizations
##
## * From source: `packages/source/k6` builds the same release.
## * Linux x86_64: upstream's release archive `k6-v2.4.0-linux-amd64.tar.gz`,
##   a static, cgo-free build that holds `k6` under
##   `k6-v2.4.0-linux-amd64/`, which `stripComponents = 1` removes. Its
##   SHA-256 is the one upstream's `k6-v2.4.0-checksums.txt` lists, and it
##   matches the downloaded archive (2026-12-10).
##
## Upstream also publishes archives and packages for other platforms; only
## Linux x86_64 is pinned here.

import repro_project_dsl

const
  K6Version = "2.4.0"
  K6Base = "https://github.com/grafana/k6/releases/download/v" & K6Version &
    "/k6-v" & K6Version

package k6:
  versions:
    "2.4.0":
      sourceRepository = "https://github.com/grafana/k6"

  provisioning:
    tarball url = K6Base & "-linux-amd64.tar.gz",
      sha256 = "5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "k6",
      packageId = "k6@" & K6Version,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:k6@" & K6Version &
        ":linux-x86_64:sha256:5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87",
      version = K6Version

  executable k6:
    discard
