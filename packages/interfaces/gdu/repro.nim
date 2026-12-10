## gdu -- a fast disk usage analyzer, a friendlier `du` (dundee/gdu).
##
## `gdu <dir>` opens an interactive tree of a directory's disk usage;
## `gdu --non-interactive <dir>` prints it and exits.
##
## Version 6.0.0, the latest upstream release. The from-source recipe
## `packages/source/gdu` builds the same release. The Nix realization follows
## the catalog's shared nixpkgs pin, which carries the older 5.32.0, so it
## realizes that version until the pin moves.
##
## Each release asset is a `.tgz` holding one executable named after the
## asset (`gdu_linux_arm64`), not `gdu`, so every slice declares that file
## and `executableAlias = "gdu"` puts the program on PATH under its own
## name. On Linux x86_64 the slice is upstream's `_static` build: the plain
## `gdu_linux_amd64` is a PIE that names `/lib64/ld-linux-x86-64.so.2` as its
## interpreter. Each SHA-256 below is the one upstream publishes in the
## release's GPG-signed `sha256sums.txt`, and matches the bytes downloaded
## (2026-12-10). Upstream's Windows asset (`gdu_windows_amd64.exe.zip`) is not
## declared here: it holds `gdu_windows_amd64.exe`, and whether the alias
## would need the `.exe` suffix on Windows has not been checked.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GduInterfaceVersion = "6.0.0"
  GduReleaseBase = "https://github.com/dundee/gdu/releases/download/v" &
    GduInterfaceVersion & "/gdu_"

package gdu:
  provisioning:
    nixPackage "nixpkgs#gdu", executablePath = "bin/gdu",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GduReleaseBase & "linux_amd64_static.tgz",
      sha256 = "c0de68a7f58f69216804d46c3bc24c22a630e770e33081c833cb3a13a6e29d93",
      archiveType = "tar.gz",
      executablePath = "gdu_linux_amd64_static",
      executableAlias = "gdu",
      version = GduInterfaceVersion,
      packageId = "gdu@" & GduInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gdu@" & GduInterfaceVersion &
        ":linux-x86_64:sha256:c0de68a7f58f69216804d46c3bc24c22a630e770e33081c833cb3a13a6e29d93"

    tarball url = GduReleaseBase & "linux_arm64.tgz",
      sha256 = "27c15cf3a7c6d85076e948f02db914501302a91f41e57ea54a7627479900d217",
      archiveType = "tar.gz",
      executablePath = "gdu_linux_arm64",
      executableAlias = "gdu",
      version = GduInterfaceVersion,
      packageId = "gdu@" & GduInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:gdu@" & GduInterfaceVersion &
        ":linux-aarch64:sha256:27c15cf3a7c6d85076e948f02db914501302a91f41e57ea54a7627479900d217"

    tarball url = GduReleaseBase & "darwin_amd64.tgz",
      sha256 = "0440a45be7955a932f675435f678889a81f5148e876191b4595599f18759597f",
      archiveType = "tar.gz",
      executablePath = "gdu_darwin_amd64",
      executableAlias = "gdu",
      version = GduInterfaceVersion,
      packageId = "gdu@" & GduInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:gdu@" & GduInterfaceVersion &
        ":macos-x86_64:sha256:0440a45be7955a932f675435f678889a81f5148e876191b4595599f18759597f"

    tarball url = GduReleaseBase & "darwin_arm64.tgz",
      sha256 = "7c149764a74b7d153a0d192109fa6d35162ccaaa517e5661816949ff1c1b1933",
      archiveType = "tar.gz",
      executablePath = "gdu_darwin_arm64",
      executableAlias = "gdu",
      version = GduInterfaceVersion,
      packageId = "gdu@" & GduInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:gdu@" & GduInterfaceVersion &
        ":macos-aarch64:sha256:7c149764a74b7d153a0d192109fa6d35162ccaaa517e5661816949ff1c1b1933"
