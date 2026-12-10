## opentofu -- OpenTofu, the open-source infrastructure-as-code tool forked
## from Terraform (https://opentofu.org).
##
## The canonical identity of the package. The command is `tofu`.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `opentofu`.
## * Upstream's release archives for 1.12.12
##   (https://github.com/opentofu/opentofu/releases/tag/v1.12.12):
##   `tofu_1.12.12_linux_<arch>.tar.gz`, each holding `tofu`, `LICENSE`,
##   `README.md` and `CHANGELOG.md` at the top level, with no directory
##   around them. The executable is static.
## * From source: `packages/source/opentofu` builds the same 1.12.12.
##
## 1.12.12 rather than the newer 1.12.13 or 1.13.x: their `go.mod` files
## require Go 1.26.11 and 1.27.4, newer than any Go the catalog provides
## (1.26.10), so the source recipe cannot build them yet, and both
## realizations stay on one version.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `tofu_1.12.12_SHA256SUMS` (read 2026-12-10); the linux_amd64 archive was
## also downloaded and hashed, and matches.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  OpentofuVersion = "1.12.12"
  OpentofuBase = "https://github.com/opentofu/opentofu/releases/download/v" &
    OpentofuVersion & "/tofu_" & OpentofuVersion & "_"

package opentofu:
  provisioning:
    nixPackage "nixpkgs#opentofu", executablePath = "bin/tofu",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = OpentofuBase & "linux_amd64.tar.gz",
      sha256 = "b2a2e0ebdebf410d07706e67fb1b6ffc27e049dd80600188d9acc9634035e3a7",
      archiveType = "tar.gz",
      executablePath = "tofu",
      packageId = "opentofu@" & OpentofuVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:opentofu@" & OpentofuVersion &
        ":linux-x86_64:sha256:b2a2e0ebdebf410d07706e67fb1b6ffc27e049dd80600188d9acc9634035e3a7",
      version = OpentofuVersion

    tarball url = OpentofuBase & "linux_arm64.tar.gz",
      sha256 = "6fff506545782de496d7cb29653359b9fca29b0b9979eb9e985fd8092e89f289",
      archiveType = "tar.gz",
      executablePath = "tofu",
      packageId = "opentofu@" & OpentofuVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:opentofu@" & OpentofuVersion &
        ":linux-aarch64:sha256:6fff506545782de496d7cb29653359b9fca29b0b9979eb9e985fd8092e89f289",
      version = OpentofuVersion
