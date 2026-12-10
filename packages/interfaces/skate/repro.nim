## skate -- Charm's personal key-value store (charmbracelet/skate):
## `skate set`, `skate get`, `skate list` and `skate delete` over local
## databases kept under the user's data directory.
##
## ## Realizations
##
## * Nix: `nixpkgs#skate` at the catalog's shared nixpkgs pin, which carries
##   1.0.1, not the 1.1.0 the archives below and the source recipe pin. A
##   consumer that needs 1.1 names a range and gets an archive arm.
## * Upstream's release archives for 1.1.0
##   (https://github.com/charmbracelet/skate/releases/tag/v1.1.0):
##   `skate_1.1.0_<OS>_<arch>.tar.gz` for Linux and Darwin on x86_64 and
##   arm64, and `skate_1.1.0_Windows_x86_64.zip`. Each holds the executable
##   beside `LICENSE` and `README.md` under `skate_1.1.0_<OS>_<arch>/`, which
##   `stripComponents = 1` removes. Upstream publishes no Windows arm64 build.
## * From source: `packages/source/skate` builds the same release.
##
## Every arm declares its `version`, so a ranged `uses:` can select it.
##
## Every SHA-256 below is the one upstream's `checksums.txt` for the release
## lists. Each archive was downloaded and its digest recomputed to match
## (2026-12-10), and its listing holds the executable at `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SkateVersion = "1.1.0"
  SkateBase = "https://github.com/charmbracelet/skate/releases/download/v" &
    SkateVersion & "/skate_" & SkateVersion & "_"

package skate:
  provisioning:
    nixPackage "nixpkgs#skate", executablePath = "bin/skate",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SkateBase & "Linux_x86_64.tar.gz",
      sha256 = "7bfb03f62dcb1c76a7dec55403b897a5b176da78bb9dfc783e678f03d0aae8ca",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "skate",
      packageId = "skate@" & SkateVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:skate@" & SkateVersion &
        ":linux-x86_64:sha256:7bfb03f62dcb1c76a7dec55403b897a5b176da78bb9dfc783e678f03d0aae8ca",
      version = SkateVersion

    tarball url = SkateBase & "Linux_arm64.tar.gz",
      sha256 = "bb8b413929f4b17d87ec84920316151dbd14090331a7a8fa90958daa4c65a12c",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "skate",
      packageId = "skate@" & SkateVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:skate@" & SkateVersion &
        ":linux-aarch64:sha256:bb8b413929f4b17d87ec84920316151dbd14090331a7a8fa90958daa4c65a12c",
      version = SkateVersion

    tarball url = SkateBase & "Darwin_x86_64.tar.gz",
      sha256 = "7ba15cdb3a1701a630c4dad31b0345d9b950955d5ad26df57ed7418bca6823bc",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "skate",
      packageId = "skate@" & SkateVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:skate@" & SkateVersion &
        ":macos-x86_64:sha256:7ba15cdb3a1701a630c4dad31b0345d9b950955d5ad26df57ed7418bca6823bc",
      version = SkateVersion

    tarball url = SkateBase & "Darwin_arm64.tar.gz",
      sha256 = "4d5502c93c2dcd281477d80f734d08ec5fee1074e413b68cb58fc3e233d690e8",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "skate",
      packageId = "skate@" & SkateVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:skate@" & SkateVersion &
        ":macos-aarch64:sha256:4d5502c93c2dcd281477d80f734d08ec5fee1074e413b68cb58fc3e233d690e8",
      version = SkateVersion

    tarball url = SkateBase & "Windows_x86_64.zip",
      sha256 = "c7378f0192c0cb0aaa07cd1057453e644d0be2101139d66ae20d28b48b6b8b52",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "skate.exe",
      packageId = "skate@" & SkateVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:skate@" & SkateVersion &
        ":windows-x86_64:sha256:c7378f0192c0cb0aaa07cd1057453e644d0be2101139d66ae20d28b48b6b8b52",
      version = SkateVersion
