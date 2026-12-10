## dasel -- dasel (TomWright/dasel), the `dasel` command: one query language
## to select, change and convert data in JSON, YAML, TOML, XML, CSV and the
## other formats it reads and writes.
##
## The package and its command are both `dasel`.
##
## Upstream ships bare executables with no archive around them, named
## `dasel_<os>_<arch>` (`.exe` on Windows), so every slice is
## `archiveType = "raw"` and the realize step renames the download to the
## declared `executablePath`. The release has Linux and macOS builds for
## x86_64 and aarch64 and a Windows build for x86_64; upstream publishes no
## Windows arm64 build. The Linux builds are static (cgo off).
##
## Version 3.12.0, the version `packages/source/dasel` builds from source.
## Every arm declares it, so a ranged `uses:` (`"dasel >=3"`) can select
## them. There is no Nix realization: the catalog's shared nixpkgs pin
## carries dasel 2.8.1, and dasel 3 changed the command line (`-i`/`-o`
## name the input and output formats where dasel 2 had `-r`/`-w` and used
## `-o` for an output file, and the selector syntax changed with them), so
## `nixpkgs#dasel` at that pin would realize a different interface under
## the same name.
##
## Upstream publishes no checksums for its release assets. Each SHA-256 below
## was computed over the file downloaded on 2026-12-10, which `file` reads as
## the executable for the platform the slice names; Scoop's manifest pins the
## same digest for the Windows x86_64 build.

import repro_project_dsl

const
  DaselVersion = "3.12.0"
  DaselBase = "https://github.com/TomWright/dasel/releases/download/v" &
    DaselVersion & "/dasel_"

package dasel:
  provisioning:
    tarball url = DaselBase & "linux_amd64",
      sha256 = "1d998f5e56b0adc4c954195537aaffcaea54e07eb33ce23129917af6f892005d",
      archiveType = "raw",
      executablePath = "dasel",
      packageId = "dasel@" & DaselVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dasel@" & DaselVersion &
        ":linux-x86_64:sha256:1d998f5e56b0adc4c954195537aaffcaea54e07eb33ce23129917af6f892005d",
      version = DaselVersion

    tarball url = DaselBase & "linux_arm64",
      sha256 = "d5d1e25bf8106fcc8c1b85e91739b085937da3302f52d555cefd355aeb60f209",
      archiveType = "raw",
      executablePath = "dasel",
      packageId = "dasel@" & DaselVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dasel@" & DaselVersion &
        ":linux-aarch64:sha256:d5d1e25bf8106fcc8c1b85e91739b085937da3302f52d555cefd355aeb60f209",
      version = DaselVersion

    tarball url = DaselBase & "darwin_amd64",
      sha256 = "68b7794f427d4d3d5ea7b653b13c1f723c0d0598d313268994208bbd2f00075d",
      archiveType = "raw",
      executablePath = "dasel",
      packageId = "dasel@" & DaselVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:dasel@" & DaselVersion &
        ":macos-x86_64:sha256:68b7794f427d4d3d5ea7b653b13c1f723c0d0598d313268994208bbd2f00075d",
      version = DaselVersion

    tarball url = DaselBase & "darwin_arm64",
      sha256 = "f18cdb60e47ca7a866b8007c720645a6448131cda3a762b478308d72ae853e08",
      archiveType = "raw",
      executablePath = "dasel",
      packageId = "dasel@" & DaselVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:dasel@" & DaselVersion &
        ":macos-aarch64:sha256:f18cdb60e47ca7a866b8007c720645a6448131cda3a762b478308d72ae853e08",
      version = DaselVersion

    tarball url = DaselBase & "windows_amd64.exe",
      sha256 = "1baf2ce31c3373c7ebbfd51c8a5cbc117d4a16c92f0ec4b2e1385afe1d9558e4",
      archiveType = "raw",
      executablePath = "dasel.exe",
      packageId = "dasel@" & DaselVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:dasel@" & DaselVersion &
        ":windows-x86_64:sha256:1baf2ce31c3373c7ebbfd51c8a5cbc117d4a16c92f0ec4b2e1385afe1d9558e4",
      version = DaselVersion
