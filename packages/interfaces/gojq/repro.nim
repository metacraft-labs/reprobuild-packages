## gojq -- a pure-Go implementation of jq (itchyny/gojq), the `gojq` command:
## jq's filter language over JSON, and over YAML with `--yaml-input` and
## `--yaml-output`.
##
## The package and its command are both `gojq`. It installs no `jq` alias,
## so it sits beside the C jq rather than standing in for it.
##
## The release assets are upstream's own for 0.12.20, built by its Makefile's
## `cross` target (goxz) and named `gojq_v<version>_<os>_<arch>`: a tar.gz
## for Linux and a zip for macOS and Windows, x86_64 and aarch64 on each.
## Every archive wraps the executable in one `gojq_v<version>_<os>_<arch>/`
## directory beside the licence, the changelog and the zsh completion
## `_gojq`, so each slice strips one component. The Linux builds are static.
##
## Version 0.12.20, the version `packages/source/gojq` builds from source.
## Every archive arm declares it, so a ranged `uses:` can select them. The
## Nix realization follows the catalog's shared nixpkgs pin, which carries
## 0.12.18; it declares no version, so it serves only an unranged `uses:`.
##
## Upstream publishes no checksums for its release assets. Each SHA-256 below
## was computed over the bytes downloaded on 2026-12-10, whose member lists
## were read to place `executablePath`; the AUR's `gojq-bin` PKGBUILD pins
## the same two Linux digests.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GojqVersion = "0.12.20"
  GojqBase = "https://github.com/itchyny/gojq/releases/download/v" &
    GojqVersion & "/gojq_v" & GojqVersion & "_"

package gojq:
  provisioning:
    nixPackage "nixpkgs#gojq", executablePath = "bin/gojq",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GojqBase & "linux_amd64.tar.gz",
      sha256 = "92ce2328ce3099532d2b23abfa25a348ecdc48caa584d821feab563f7df4a856",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gojq",
      packageId = "gojq@" & GojqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":linux-x86_64:sha256:92ce2328ce3099532d2b23abfa25a348ecdc48caa584d821feab563f7df4a856",
      version = GojqVersion

    tarball url = GojqBase & "linux_arm64.tar.gz",
      sha256 = "14384db99511f57f0dcb35c7b825f8afd5407f9c203631aad4dd163af1856c35",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gojq",
      packageId = "gojq@" & GojqVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":linux-aarch64:sha256:14384db99511f57f0dcb35c7b825f8afd5407f9c203631aad4dd163af1856c35",
      version = GojqVersion

    tarball url = GojqBase & "darwin_amd64.zip",
      sha256 = "142a0c2f17802ca9a290ca8498adfcf5ec19d8c14b13303c9329511e70dae5bc",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "gojq",
      packageId = "gojq@" & GojqVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":macos-x86_64:sha256:142a0c2f17802ca9a290ca8498adfcf5ec19d8c14b13303c9329511e70dae5bc",
      version = GojqVersion

    tarball url = GojqBase & "darwin_arm64.zip",
      sha256 = "54be17aae49787bb92759bb8662b80f66b9655d42fe3b9e4c39a0c3587962afd",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "gojq",
      packageId = "gojq@" & GojqVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":macos-aarch64:sha256:54be17aae49787bb92759bb8662b80f66b9655d42fe3b9e4c39a0c3587962afd",
      version = GojqVersion

    tarball url = GojqBase & "windows_amd64.zip",
      sha256 = "fa418a4a97422d10e4f65f093ea4c35eab239f9c0957810d4f4fc1c4253fbf7c",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "gojq.exe",
      packageId = "gojq@" & GojqVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":windows-x86_64:sha256:fa418a4a97422d10e4f65f093ea4c35eab239f9c0957810d4f4fc1c4253fbf7c",
      version = GojqVersion

    tarball url = GojqBase & "windows_arm64.zip",
      sha256 = "823e1ae11ba4638be8c2c21a60440cafec640e4d028c4ad4eeed06def5556769",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "gojq.exe",
      packageId = "gojq@" & GojqVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:gojq@" & GojqVersion &
        ":windows-aarch64:sha256:823e1ae11ba4638be8c2c21a60440cafec640e4d028c4ad4eeed06def5556769",
      version = GojqVersion
