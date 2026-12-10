## freeze -- Charm's renderer of code and terminal output to images
## (charmbracelet/freeze): `freeze main.go -o main.svg` writes an SVG, PNG or
## WebP picture of a source file, a command's ANSI output or stdin.
##
## ## Realizations
##
## * Nix: `nixpkgs#charm-freeze` at the catalog's shared nixpkgs pin, which
##   carries this same 0.2.2. Not `nixpkgs#freeze`: that attribute is an
##   unrelated program that shares the command name (optiv/Freeze, 1.3 at
##   the pinned revision), so it would realize the wrong tool.
## * Upstream's release archives for 0.2.2
##   (https://github.com/charmbracelet/freeze/releases/tag/v0.2.2):
##   `freeze_0.2.2_<OS>_<arch>.tar.gz` for Linux and Darwin on x86_64 and
##   arm64, and `freeze_0.2.2_Windows_x86_64.zip`. Each holds the executable
##   beside `LICENSE` and `README.md` under `freeze_0.2.2_<OS>_<arch>/`,
##   which `stripComponents = 1` removes. Upstream publishes no Windows arm64
##   build.
## * From source: `packages/source/freeze` builds the same release.
##
## Every arm declares its `version`, so a ranged `uses:` can select it.
##
## Every SHA-256 below is the one upstream's `checksums.txt` for the release
## lists. Each archive was downloaded and its digest recomputed to match
## (2026-12-10), and its listing holds the executable at `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  FreezeVersion = "0.2.2"
  FreezeBase = "https://github.com/charmbracelet/freeze/releases/download/v" &
    FreezeVersion & "/freeze_" & FreezeVersion & "_"

package freeze:
  provisioning:
    nixPackage "nixpkgs#charm-freeze", executablePath = "bin/freeze",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = FreezeBase & "Linux_x86_64.tar.gz",
      sha256 = "012fdbdd16c0c19570f9052aac34d16d93d7d0d3b565b05374cc59492f53539b",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "freeze",
      packageId = "freeze@" & FreezeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:freeze@" & FreezeVersion &
        ":linux-x86_64:sha256:012fdbdd16c0c19570f9052aac34d16d93d7d0d3b565b05374cc59492f53539b",
      version = FreezeVersion

    tarball url = FreezeBase & "Linux_arm64.tar.gz",
      sha256 = "ba1164c2e6d573af32df13ddc5868f7cdfc8b9992f26f53695787ca5f4274023",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "freeze",
      packageId = "freeze@" & FreezeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:freeze@" & FreezeVersion &
        ":linux-aarch64:sha256:ba1164c2e6d573af32df13ddc5868f7cdfc8b9992f26f53695787ca5f4274023",
      version = FreezeVersion

    tarball url = FreezeBase & "Darwin_x86_64.tar.gz",
      sha256 = "7ba01bc3f7f255bee2fe84847e8beeb1caa84914a49f4cf32e0147693d5e385f",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "freeze",
      packageId = "freeze@" & FreezeVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:freeze@" & FreezeVersion &
        ":macos-x86_64:sha256:7ba01bc3f7f255bee2fe84847e8beeb1caa84914a49f4cf32e0147693d5e385f",
      version = FreezeVersion

    tarball url = FreezeBase & "Darwin_arm64.tar.gz",
      sha256 = "6936ebad96dda73a6c952d7e945106916c4d4345334828109b4db6ddbb9aabee",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "freeze",
      packageId = "freeze@" & FreezeVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:freeze@" & FreezeVersion &
        ":macos-aarch64:sha256:6936ebad96dda73a6c952d7e945106916c4d4345334828109b4db6ddbb9aabee",
      version = FreezeVersion

    tarball url = FreezeBase & "Windows_x86_64.zip",
      sha256 = "971fc4b83ca797835505929620012db39a9c5aa849dccca369e852575fb1d344",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "freeze.exe",
      packageId = "freeze@" & FreezeVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:freeze@" & FreezeVersion &
        ":windows-x86_64:sha256:971fc4b83ca797835505929620012db39a9c5aa849dccca369e852575fb1d344",
      version = FreezeVersion
