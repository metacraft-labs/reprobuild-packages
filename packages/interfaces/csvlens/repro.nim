## csvlens -- a command-line CSV viewer (YS-L/csvlens): pages through a CSV
## file like `less`, with search, filtering and column freezing.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/csvlens` builds the same version from its
## crates.io crate.
##
## ## Realizations
##
## Upstream's release archive for 0.15.1
## (https://github.com/YS-L/csvlens/releases/tag/v0.15.1), built by
## cargo-dist: `csvlens-x86_64-unknown-linux-musl.tar.xz`, the static musl
## build rather than the glibc one, so the binary runs whatever the host's
## libc. It holds `csvlens` beside `README.md`, `CHANGELOG.md` and `LICENSE`
## under `csvlens-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes. Only Linux x86_64 is pinned here; upstream also publishes Linux
## aarch64, macOS and Windows builds.
##
## The arm declares its `version`, because the engine offers an arm without
## one only to uses that name no version range.
##
## The SHA-256 below was computed over the downloaded archive and matches
## both the `.sha256` file upstream publishes beside it and its `sha256.sum`
## for the release (2026-12-10). The archive's listing was checked (the
## binary is a static-pie x86-64 ELF); the binary was not run here.

import repro_project_dsl

const
  CsvlensReleaseVersion = "0.15.1"
  CsvlensReleaseBase = "https://github.com/YS-L/csvlens/releases/download/v" &
    CsvlensReleaseVersion & "/csvlens-"

package csvlens:
  provisioning:
    tarball url = CsvlensReleaseBase & "x86_64-unknown-linux-musl.tar.xz",
      sha256 = "ab086b420e453618fd1544eb4e09cc98279e8570b739725592feb241cd1bef4b",
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "csvlens",
      packageId = "csvlens@" & CsvlensReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:csvlens@" & CsvlensReleaseVersion &
        ":linux-x86_64:sha256:ab086b420e453618fd1544eb4e09cc98279e8570b739725592feb241cd1bef4b",
      version = CsvlensReleaseVersion
