## miller -- Miller (johnkerl/miller), the `mlr` command: awk-, sed-, cut- and
## sort-like processing of name-indexed records in CSV, TSV, JSON, NIDX and
## the other formats it reads and writes, and conversion between them.
##
## The package is `miller`; the command it publishes is `mlr`.
##
## The release assets are upstream's own for 6.24.0, as its `.goreleaser.yml`
## names them (`miller-<version>-<os>-<arch>`): a tar.gz for Linux and macOS,
## x86_64 and aarch64, and a zip for Windows x86_64 and aarch64. Every
## archive wraps the executable in one `miller-<version>-<os>-<arch>/`
## directory beside `LICENSE.txt` and `README.md`, so each slice strips one
## component. The Linux builds are static (cgo off).
##
## Version 6.24.0, the version `packages/source/miller` builds from source.
## Every archive arm declares it, so a ranged `uses:` (`"miller >=6.24"`) can
## select them. The Nix realization follows the catalog's shared nixpkgs pin,
## which carries an older miller (6.15.0); it declares no version, so it
## serves only an unranged `uses:`.
##
## Each SHA-256 below is the one upstream publishes for the asset in
## `miller-6.24.0-checksums.txt` beside it, and matches the bytes downloaded
## on 2026-12-10, whose member lists were read to place `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  MillerVersion = "6.24.0"
  MillerBase = "https://github.com/johnkerl/miller/releases/download/v" &
    MillerVersion & "/miller-" & MillerVersion & "-"

package miller:
  provisioning:
    nixPackage "nixpkgs#miller", executablePath = "bin/mlr",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = MillerBase & "linux-amd64.tar.gz",
      sha256 = "2077af0043ad9e65e9037a86d137779c6b48ee4e199810c7d58ddcf2068cb0d9",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mlr",
      packageId = "miller@" & MillerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":linux-x86_64:sha256:2077af0043ad9e65e9037a86d137779c6b48ee4e199810c7d58ddcf2068cb0d9",
      version = MillerVersion

    tarball url = MillerBase & "linux-arm64.tar.gz",
      sha256 = "dcceb5ed42e2f19b06886de4122636abe321f28ab01334e6d45675fee0def7f4",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mlr",
      packageId = "miller@" & MillerVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":linux-aarch64:sha256:dcceb5ed42e2f19b06886de4122636abe321f28ab01334e6d45675fee0def7f4",
      version = MillerVersion

    tarball url = MillerBase & "darwin-amd64.tar.gz",
      sha256 = "0dfb23bb7707761c0757a0bf8532a5c12ac7dc6d81892b6723b4ec56332cc2b9",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mlr",
      packageId = "miller@" & MillerVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":macos-x86_64:sha256:0dfb23bb7707761c0757a0bf8532a5c12ac7dc6d81892b6723b4ec56332cc2b9",
      version = MillerVersion

    tarball url = MillerBase & "darwin-arm64.tar.gz",
      sha256 = "a7dcddfecd6bcc63524586794342f76c70f16988dab94c5d8ae50aafb5791a72",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mlr",
      packageId = "miller@" & MillerVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":macos-aarch64:sha256:a7dcddfecd6bcc63524586794342f76c70f16988dab94c5d8ae50aafb5791a72",
      version = MillerVersion

    tarball url = MillerBase & "windows-amd64.zip",
      sha256 = "c3f4bfc178b0263dc4cdb4d7da1cf605a16e0ee29b4b0efbce4f459101e5d189",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "mlr.exe",
      packageId = "miller@" & MillerVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":windows-x86_64:sha256:c3f4bfc178b0263dc4cdb4d7da1cf605a16e0ee29b4b0efbce4f459101e5d189",
      version = MillerVersion

    tarball url = MillerBase & "windows-arm64.zip",
      sha256 = "73b141883a936a9b8981e6c0fe5c7713c90bea343078968ca8d8af730897bcc2",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "mlr.exe",
      packageId = "miller@" & MillerVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:miller@" & MillerVersion &
        ":windows-aarch64:sha256:73b141883a936a9b8981e6c0fe5c7713c90bea343078968ca8d8af730897bcc2",
      version = MillerVersion
