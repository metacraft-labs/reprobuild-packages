## speedtest-go -- a command-line client and Go library that measures
## latency, download and upload speed against Ookla's speedtest.net servers
## (showwin/speedtest-go).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## Upstream's own Linux x86_64 build of 1.8.3, the latest release
## (https://github.com/showwin/speedtest-go/releases/tag/v1.8.3):
## `speedtest-go_1.8.3_Linux_x86_64.tar.gz`, with the executable
## `speedtest-go` at its root beside `LICENSE` and `README.md`, so nothing is
## stripped. It is a static Go program (`CGO_ENABLED=0`), built by
## upstream's GoReleaser configuration.
##
## The SHA-256 below is the one upstream publishes for the archive in the
## release's `checksums.txt`; the archive downloaded from the release matched
## it (2026-12-10). The Go build information inside the executable, read
## without running it, names module `github.com/showwin/speedtest-go` v1.8.3
## at commit `df849caf`, the commit the `v1.8.3` tag points at. Not built
## here: the arm is upstream's prebuilt executable, and it was not run when
## it was pinned.
##
## No Nix arm: the pinned nixpkgs carries speedtest-go 1.7.10, a different
## release. No from-source recipe yet; 1.8.3's `go.mod` asks for Go 1.26,
## which the catalog's `go` identity provides.

import repro_project_dsl

const
  SpeedtestGoVersion = "1.8.3"
  SpeedtestGoBase = "https://github.com/showwin/speedtest-go/releases/download/v" &
    SpeedtestGoVersion & "/speedtest-go_" & SpeedtestGoVersion & "_"

package `speedtest-go`:
  provisioning:
    tarball url = SpeedtestGoBase & "Linux_x86_64.tar.gz",
      sha256 = "c55caae22927cd719a2f8c0bef96ecf74b5fe8ca919ff9200d76328ae5de9477",
      archiveType = "tar.gz",
      executablePath = "speedtest-go",
      packageId = "speedtest-go@" & SpeedtestGoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:speedtest-go@" & SpeedtestGoVersion &
        ":linux-x86_64:sha256:c55caae22927cd719a2f8c0bef96ecf74b5fe8ca919ff9200d76328ae5de9477",
      version = SpeedtestGoVersion
