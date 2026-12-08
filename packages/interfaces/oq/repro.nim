## oq -- the org-query CLI (agent-harbor/oq): queries, edits and validates
## Org-mode documents from the command line.
##
## It is provisioned from upstream's release archives, so a dev environment
## (Agent Harbor's is the one it is pinned for) can declare it on every
## platform upstream builds, Windows included.
## It has no Nix realization: nixpkgs has no package for this tool, and its
## `oq` attribute is a different program that shares the name
## (Blacksmoke16's jq wrapper for YAML and XML, 1.3.4 at the pinned nixpkgs
## revision), so `nixpkgs#oq` would realize the wrong command.
##
## ## Realizations
##
## Upstream's release archives for 0.1.0
## (https://github.com/agent-harbor/oq/releases/tag/v0.1.0), named with
## Node's platform spellings: `oq-v0.1.0-<platform>.tar.gz` for `win32-x64`,
## `win32-arm64`, `linux-x64`, `linux-arm64` and `darwin-arm64`. Each holds
## `oq` (`oq.exe` on Windows), `LICENSE` and `README.md` under
## `oq-v0.1.0-<platform>/`, which `stripComponents = 1` removes. The Linux
## builds are static (musl). Upstream publishes no macOS x86_64 build (see
## `tools/platform-coverage.tsv`). The same archives are mirrored
## byte-identically at https://downloads.agent-harbor.com/oq/v0.1.0/; the
## GitHub release is pinned here, the upstream origin the other release
## archive interfaces in this catalog pin too.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only ("offered: unversioned"), and Agent
## Harbor's dev environment names its tools with a range (`"oq >=0.1"`).
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release and matches the `.sha256` file upstream publishes beside it
## (2026-12-08). Upstream also signs each archive and each `.sha256` file
## (`.asc`) with the Agent Harbor release key,
## A5369D358049F91F16004FC3C50BA8F784E3AC24.

import repro_project_dsl

const
  OqVersion = "0.1.0"
  OqBase = "https://github.com/agent-harbor/oq/releases/download/v" &
    OqVersion & "/oq-v" & OqVersion

package oq:
  provisioning:
    tarball url = OqBase & "-win32-x64.tar.gz",
      sha256 = "62752b36abe6639c3b5579e09ed3cab18cf726aa47e8482d9168cfb294bdd3b8",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "oq.exe",
      packageId = "oq@" & OqVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:oq@" & OqVersion &
        ":windows-x86_64:sha256:62752b36abe6639c3b5579e09ed3cab18cf726aa47e8482d9168cfb294bdd3b8",
      version = OqVersion

    tarball url = OqBase & "-win32-arm64.tar.gz",
      sha256 = "c1e1cfc766599026260f1f62593d403e03634c692922e5d96a449ea65552e7f0",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "oq.exe",
      packageId = "oq@" & OqVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:oq@" & OqVersion &
        ":windows-aarch64:sha256:c1e1cfc766599026260f1f62593d403e03634c692922e5d96a449ea65552e7f0",
      version = OqVersion

    tarball url = OqBase & "-linux-x64.tar.gz",
      sha256 = "2c5f301867ffc15648c560089cf6fc06902e3f264942c6c990545680b4d0ef49",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "oq",
      packageId = "oq@" & OqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:oq@" & OqVersion &
        ":linux-x86_64:sha256:2c5f301867ffc15648c560089cf6fc06902e3f264942c6c990545680b4d0ef49",
      version = OqVersion

    tarball url = OqBase & "-linux-arm64.tar.gz",
      sha256 = "e5d1c26cc2a5cdd930cec8ec1821dabcd37ee9ad906bcdec99dc179dd2c56f7e",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "oq",
      packageId = "oq@" & OqVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:oq@" & OqVersion &
        ":linux-aarch64:sha256:e5d1c26cc2a5cdd930cec8ec1821dabcd37ee9ad906bcdec99dc179dd2c56f7e",
      version = OqVersion

    tarball url = OqBase & "-darwin-arm64.tar.gz",
      sha256 = "02b554a50efd10aca9a83de0d1b42057003be93ee89ee0e87b896dd494318abe",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "oq",
      packageId = "oq@" & OqVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:oq@" & OqVersion &
        ":macos-aarch64:sha256:02b554a50efd10aca9a83de0d1b42057003be93ee89ee0e87b896dd494318abe",
      version = OqVersion
