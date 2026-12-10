## librespeed-cli -- the command-line client for LibreSpeed
## (librespeed/speedtest-cli): measures latency, jitter, download and upload
## speed against the public LibreSpeed servers or a self-hosted LibreSpeed
## instance given with `--server-json` or `--local-json`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## repository is called `speedtest-cli` and its build is named
## `librespeed-cli`; this identity uses the latter, as nixpkgs does, because
## `speedtest-cli` is a different program (sivel/speedtest-cli, the Ookla
## client, `packages/interfaces/speedtest-cli`).
##
## ## Realizations
##
## Upstream's own Linux x86_64 build of 1.0.15, the latest release
## (https://github.com/librespeed/speedtest-cli/releases/tag/v1.0.15):
## `librespeed-cli_1.0.15_linux_amd64.tar.gz`, with the executable
## `librespeed-cli` at its root beside `LICENSE`, so nothing is stripped. It
## is a static Go program (`CGO_ENABLED=0`) that upstream's GoReleaser
## configuration compresses with UPX.
##
## The SHA-256 below is the one upstream publishes for the archive in the
## release's `checksums.txt`; the archive downloaded from the release matched
## it (2026-12-10). The executable, read after `upx -d` without running it,
## carries the version string `v1.0.15`. Not built here: the arm is
## upstream's prebuilt executable, and it was not run when it was pinned.
##
## No Nix arm: the pinned nixpkgs carries librespeed-cli 1.0.12, a different
## release. No from-source recipe yet; 1.0.15's `go.mod` asks for Go 1.26.0,
## which the catalog's `go` identity provides.

import repro_project_dsl

const
  LibrespeedCliVersion = "1.0.15"
  LibrespeedCliBase = "https://github.com/librespeed/speedtest-cli/releases/download/v" &
    LibrespeedCliVersion & "/librespeed-cli_" & LibrespeedCliVersion & "_"

package `librespeed-cli`:
  provisioning:
    tarball url = LibrespeedCliBase & "linux_amd64.tar.gz",
      sha256 = "78c94e6e9cdd69bc4c3fb393ef12a132363a0e9b3f725c5cfd193de5b66e11de",
      archiveType = "tar.gz",
      executablePath = "librespeed-cli",
      packageId = "librespeed-cli@" & LibrespeedCliVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:librespeed-cli@" & LibrespeedCliVersion &
        ":linux-x86_64:sha256:78c94e6e9cdd69bc4c3fb393ef12a132363a0e9b3f725c5cfd193de5b66e11de",
      version = LibrespeedCliVersion
