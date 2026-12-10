## nexttrace -- NextTrace, the visual route tracer (nxtrace/NTrace-core): ICMP,
## TCP and UDP traceroute that labels every hop with its ASN, owner and
## geolocation, with an optional map of the path and an MTR mode.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## Upstream's own Linux x86_64 build of 1.7.7, the latest release
## (https://github.com/nxtrace/NTrace-core/releases/tag/v1.7.7): the bare
## executable `nexttrace_linux_amd64`, with no archive around it, so the arm
## is `archiveType = "raw"` and the realize step renames the download to the
## declared `executablePath`. It is a static Go program (`CGO_ENABLED=0`)
## that upstream compresses with UPX. Upstream also publishes
## `nexttrace-tiny` and `ntr` builds of the same release, with fewer
## features; they are not this package.
##
## Upstream publishes no checksum file for its release assets, so the
## SHA-256 below was computed over the file downloaded from the GitHub
## release (2026-12-10). The Go build information inside the executable,
## read after `upx -d` without running it, names module
## `github.com/nxtrace/NTrace-core` v1.7.7 at commit `c7200172`, the commit
## the `v1.7.7` tag points at. Not built here: the arm is upstream's prebuilt
## executable, and it was not run when it was pinned.
##
## No Nix arm: the pinned nixpkgs carries nexttrace 1.5.0, a different
## release. No from-source recipe yet: 1.7.7's `go.mod` requires Go 1.27.4,
## newer than any Go the catalog's `go` identity provides (1.26.10 on Linux);
## 1.7.3 is the newest release whose `go.mod` (Go 1.26.5) that toolchain
## builds.
##
## ## Running it
##
## Tracing sends raw ICMP, TCP and UDP probes. On Linux nexttrace checks for
## root, or for both `CAP_NET_RAW` and `CAP_NET_ADMIN` in its effective
## set, and otherwise refuses to trace and prints upstream's instruction,
## `setcap cap_net_raw,cap_net_admin+eip <path to nexttrace>`. Realization
## grants no capability; run it as root or grant them to the realized file.

import repro_project_dsl

const
  NexttraceVersion = "1.7.7"
  NexttraceBase = "https://github.com/nxtrace/NTrace-core/releases/download/v" &
    NexttraceVersion & "/nexttrace_"

package nexttrace:
  provisioning:
    tarball url = NexttraceBase & "linux_amd64",
      sha256 = "69d65ad1dfbbf25e7b59247e2c36bbc522b4f38080fe7813269d57acb72b897e",
      archiveType = "raw",
      executablePath = "nexttrace",
      packageId = "nexttrace@" & NexttraceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nexttrace@" & NexttraceVersion &
        ":linux-x86_64:sha256:69d65ad1dfbbf25e7b59247e2c36bbc522b4f38080fe7813269d57acb72b897e",
      version = NexttraceVersion
