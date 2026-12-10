## air -- Air (air-verse/air, formerly cosmtrek/air), live reload for Go
## applications: it watches the tree, rebuilds and restarts the program.
##
## The name is shared. nixpkgs's `air` attribute is this tool. Homebrew's
## `air` formula is posit-dev's R formatter, which also installs a command
## named `air`; Homebrew calls this tool `go-air`. A profile that names
## `air` here means the Go tool.
##
## Air runs its build command (by default `go build -o ./tmp/main .`)
## through `/bin/sh`, so watching a Go project needs `go`. `air -v` does
## not.
##
## ## Realizations
##
## Upstream's release archive for 1.67.5
## (https://github.com/air-verse/air/releases/tag/v1.67.5) for Linux x86_64,
## `air_1.67.5_linux_amd64.tar.gz`. It has no top-level directory: `air` (a
## static executable) sits at its root beside `LICENSE` and the READMEs, so
## no component is stripped. Only Linux x86_64 is pinned; upstream also
## builds Linux 386 and arm64, macOS and Windows archives.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is the one upstream publishes for this asset in
## `air_1.67.5_checksums.txt`, and it matches the archive downloaded from the
## release (2026-12-10).
##
## `packages/source/air` builds the same version from upstream's tag
## archive.

import repro_project_dsl

const
  AirVersion = "1.67.5"
  AirBase = "https://github.com/air-verse/air/releases/download/v" &
    AirVersion & "/air_" & AirVersion & "_"

package air:
  provisioning:
    tarball url = AirBase & "linux_amd64.tar.gz",
      sha256 = "dff4e9803574ac4c2244ff813278e38479235878fdbcd67affa902f71ca747f9",
      archiveType = "tar.gz",
      executablePath = "air",
      packageId = "air@" & AirVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:air@" & AirVersion &
        ":linux-x86_64:sha256:dff4e9803574ac4c2244ff813278e38479235878fdbcd67affa902f71ca747f9",
      version = AirVersion
