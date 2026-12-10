## soft-serve -- Charm's self-hosted Git server for the command line
## (charmbracelet/soft-serve). Its command is `soft`: `soft serve` runs the
## SSH, HTTP and Git daemons; repositories, users and access are managed over
## SSH.
##
## The server runs `git` (and the Git hooks it writes are shell scripts), so
## a host that runs `soft serve` needs `git` and a shell on `PATH`. nixpkgs
## wraps the program to put both there; the source recipe declares them as
## runtime dependencies.
##
## ## Realizations
##
## * Nix: `nixpkgs#soft-serve` at the catalog's shared nixpkgs pin, which
##   carries 0.11.1, not the 0.12.4 the archives below and the source recipe
##   pin. A consumer that needs 0.12 names a range and gets an archive arm.
## * Upstream's release archives for 0.12.4
##   (https://github.com/charmbracelet/soft-serve/releases/tag/v0.12.4):
##   `soft-serve_0.12.4_<OS>_<arch>.tar.gz` for Linux and Darwin on x86_64
##   and arm64, and `soft-serve_0.12.4_Windows_x86_64.zip`. Each holds `soft`
##   beside `LICENSE`, `README.md`, `completions/` and `manpages/` under
##   `soft-serve_0.12.4_<OS>_<arch>/`, which `stripComponents = 1` removes.
##   Upstream publishes no Windows arm64 build.
## * From source: `packages/source/soft-serve` builds the same release.
##
## Every arm declares its `version`, so a ranged `uses:` can select it.
##
## Every SHA-256 below is the one upstream's `checksums.txt` for the release
## lists. Each archive was downloaded and its digest recomputed to match
## (2026-12-10), and its listing holds the executable at `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SoftServeVersion = "0.12.4"
  SoftServeBase =
    "https://github.com/charmbracelet/soft-serve/releases/download/v" &
    SoftServeVersion & "/soft-serve_" & SoftServeVersion & "_"

package `soft-serve`:
  provisioning:
    nixPackage "nixpkgs#soft-serve", executablePath = "bin/soft",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SoftServeBase & "Linux_x86_64.tar.gz",
      sha256 = "bcf2e49bd95c34946708a7efe8ed5040125f84ed213bbc1a4a59982811af636b",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "soft",
      packageId = "soft-serve@" & SoftServeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:soft-serve@" & SoftServeVersion &
        ":linux-x86_64:sha256:bcf2e49bd95c34946708a7efe8ed5040125f84ed213bbc1a4a59982811af636b",
      version = SoftServeVersion

    tarball url = SoftServeBase & "Linux_arm64.tar.gz",
      sha256 = "9f70fbd02577abcad05c9bf2c91cf22f6026f92da6ae0f834dcead65271153eb",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "soft",
      packageId = "soft-serve@" & SoftServeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:soft-serve@" & SoftServeVersion &
        ":linux-aarch64:sha256:9f70fbd02577abcad05c9bf2c91cf22f6026f92da6ae0f834dcead65271153eb",
      version = SoftServeVersion

    tarball url = SoftServeBase & "Darwin_x86_64.tar.gz",
      sha256 = "0b4a74de31c1fd6f523392c4e4238daa2d6f9bdf4f44c9420b5d5cf68e4a46e4",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "soft",
      packageId = "soft-serve@" & SoftServeVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:soft-serve@" & SoftServeVersion &
        ":macos-x86_64:sha256:0b4a74de31c1fd6f523392c4e4238daa2d6f9bdf4f44c9420b5d5cf68e4a46e4",
      version = SoftServeVersion

    tarball url = SoftServeBase & "Darwin_arm64.tar.gz",
      sha256 = "563a59bc8df53c0bfee712713a1a88c11cc9e6cad7973e1361afb9deb35af7b3",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "soft",
      packageId = "soft-serve@" & SoftServeVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:soft-serve@" & SoftServeVersion &
        ":macos-aarch64:sha256:563a59bc8df53c0bfee712713a1a88c11cc9e6cad7973e1361afb9deb35af7b3",
      version = SoftServeVersion

    tarball url = SoftServeBase & "Windows_x86_64.zip",
      sha256 = "120af747596a55b241cd1fbff5923d913c578b1e39720a0cb894908c9ff72ee3",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "soft.exe",
      packageId = "soft-serve@" & SoftServeVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:soft-serve@" & SoftServeVersion &
        ":windows-x86_64:sha256:120af747596a55b241cd1fbff5923d913c578b1e39720a0cb894908c9ff72ee3",
      version = SoftServeVersion
