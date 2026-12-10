## gum -- Charm's tool for glamorous shell scripts (charmbracelet/gum):
## prompts, choosers, filters, spinners, tables and Markdown formatting as
## shell commands.
##
## ## Realizations
##
## * Nix: `nixpkgs#gum` at the catalog's shared nixpkgs pin, which carries
##   0.17.0, not the 2.0.2 the archives below and the source recipe pin. A
##   consumer that needs 2.x names a range and gets an archive arm.
## * Upstream's release archives for 2.0.2
##   (https://github.com/charmbracelet/gum/releases/tag/v2.0.2):
##   `gum_2.0.2_<OS>_<arch>.tar.gz` for Linux and Darwin on x86_64 and arm64,
##   and `gum_2.0.2_Windows_x86_64.zip`. Each holds the executable beside
##   `LICENSE`, `README.md`, `completions/` and `manpages/` under
##   `gum_2.0.2_<OS>_<arch>/`, which `stripComponents = 1` removes. The
##   binaries are static, pure-Go builds. Upstream publishes no Windows arm64
##   build.
## * From source: `packages/source/gum` builds the same release.
##
## Every arm declares its `version`, so a ranged `uses:` (`"gum >=2"`) can
## select it.
##
## Every SHA-256 below is the one upstream's `checksums.txt` for the release
## lists. Each archive was downloaded and its digest recomputed to match
## (2026-12-10), and its listing holds the executable at `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GumVersion = "2.0.2"
  GumBase = "https://github.com/charmbracelet/gum/releases/download/v" &
    GumVersion & "/gum_" & GumVersion & "_"

package gum:
  provisioning:
    nixPackage "nixpkgs#gum", executablePath = "bin/gum",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GumBase & "Linux_x86_64.tar.gz",
      sha256 = "d842e06d93dbed90af48cb8dd10698db6f22e331fc40346bb37bbc753109edc2",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gum",
      packageId = "gum@" & GumVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gum@" & GumVersion &
        ":linux-x86_64:sha256:d842e06d93dbed90af48cb8dd10698db6f22e331fc40346bb37bbc753109edc2",
      version = GumVersion

    tarball url = GumBase & "Linux_arm64.tar.gz",
      sha256 = "8ebf8b54ec1e8c81f2bb58b59ff9b70998186a4d11375f0cf357b80e0ccfa1d5",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gum",
      packageId = "gum@" & GumVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:gum@" & GumVersion &
        ":linux-aarch64:sha256:8ebf8b54ec1e8c81f2bb58b59ff9b70998186a4d11375f0cf357b80e0ccfa1d5",
      version = GumVersion

    tarball url = GumBase & "Darwin_x86_64.tar.gz",
      sha256 = "5374966c7c7199ea879fcaa525ddc6d447a098d3d35496e430a9a1ef38d30485",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gum",
      packageId = "gum@" & GumVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:gum@" & GumVersion &
        ":macos-x86_64:sha256:5374966c7c7199ea879fcaa525ddc6d447a098d3d35496e430a9a1ef38d30485",
      version = GumVersion

    tarball url = GumBase & "Darwin_arm64.tar.gz",
      sha256 = "4777a69b1170b8db23c95d5889fb32186cfda1a3ac950d339aa17e3513633890",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "gum",
      packageId = "gum@" & GumVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:gum@" & GumVersion &
        ":macos-aarch64:sha256:4777a69b1170b8db23c95d5889fb32186cfda1a3ac950d339aa17e3513633890",
      version = GumVersion

    tarball url = GumBase & "Windows_x86_64.zip",
      sha256 = "0397091dec9b4e8f00e02b90fd3eb07bf45acabbdb61d67437950f18e03a8b79",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "gum.exe",
      packageId = "gum@" & GumVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:gum@" & GumVersion &
        ":windows-x86_64:sha256:0397091dec9b4e8f00e02b90fd3eb07bf45acabbdb61d67437950f18e03a8b79",
      version = GumVersion
