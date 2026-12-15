## vegeta -- the constant-rate HTTP load-testing tool and library
## (github.com/tsenart/vegeta).
##
## ## Realizations
##
## * From source: `packages/source/vegeta` builds the same release.
## * Linux x86_64: upstream's release archive
##   `vegeta_12.13.0_linux_amd64.tar.gz`, a static, cgo-free build. The
##   archive has no top-level directory: `vegeta` is its only member. Its
##   SHA-256 is the one upstream's `vegeta_12.13.0_checksums.txt` lists, and
##   it matches the downloaded archive (2026-12-10).
##
## Upstream also publishes archives for other platforms; only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  VegetaVersion = "12.13.0"

package vegeta:
  versions:
    "12.13.0":
      sourceRepository = "https://github.com/tsenart/vegeta"

  provisioning:
    tarball url = "https://github.com/tsenart/vegeta/releases/download/v" &
        VegetaVersion & "/vegeta_" & VegetaVersion & "_linux_amd64.tar.gz",
      sha256 = "e8759ce45c14e18374bdccd3ba6068197bc3a9f9b7e484db3837f701b9d12e61",
      archiveType = "tar.gz",
      executablePath = "vegeta",
      packageId = "vegeta@" & VegetaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:vegeta@" & VegetaVersion &
        ":linux-x86_64:sha256:e8759ce45c14e18374bdccd3ba6068197bc3a9f9b7e484db3837f701b9d12e61",
      version = VegetaVersion

  executable vegeta:
    discard
