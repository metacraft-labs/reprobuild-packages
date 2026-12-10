## ctop -- a `top`-like live view of running containers' CPU, memory,
## network and I/O (bcicen/ctop).
##
## ctop talks to the Docker daemon's socket (the default connector) or reads
## runc containers' state (`-connector runc`); `ctop -v` needs neither.
##
## Version 0.7.7, the latest upstream release and the version the pinned
## nixpkgs carries. The from-source recipe `packages/source/ctop` builds the
## same release.
##
## Upstream publishes bare executables with no archive around them (and no
## `.exe` suffix on the Windows one), so every slice is `archiveType = "raw"`
## and realize renames the download to the declared `executablePath`. They
## are static, cgo-free builds. Upstream publishes no macOS arm64 build. Each
## SHA-256 below is the one upstream publishes in the release's
## `sha256sums.txt`, and matches the bytes downloaded (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CtopInterfaceVersion = "0.7.7"
  CtopReleaseBase = "https://github.com/bcicen/ctop/releases/download/v" &
    CtopInterfaceVersion & "/ctop-" & CtopInterfaceVersion & "-"

package ctop:
  provisioning:
    nixPackage "nixpkgs#ctop", executablePath = "bin/ctop",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CtopReleaseBase & "linux-amd64",
      sha256 = "b78374734ebe3d14b6edee3d5512c911c250d7fa7f3f964cb00acd3bc5a02a09",
      archiveType = "raw",
      executablePath = "ctop",
      version = CtopInterfaceVersion,
      packageId = "ctop@" & CtopInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ctop@" & CtopInterfaceVersion &
        ":linux-x86_64:sha256:b78374734ebe3d14b6edee3d5512c911c250d7fa7f3f964cb00acd3bc5a02a09"

    tarball url = CtopReleaseBase & "linux-arm64",
      sha256 = "d8d91e0fea53a8c78fa81192f078272e5a92f0ea6c4f0e38ec7c944d76e6f02f",
      archiveType = "raw",
      executablePath = "ctop",
      version = CtopInterfaceVersion,
      packageId = "ctop@" & CtopInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:ctop@" & CtopInterfaceVersion &
        ":linux-aarch64:sha256:d8d91e0fea53a8c78fa81192f078272e5a92f0ea6c4f0e38ec7c944d76e6f02f"

    tarball url = CtopReleaseBase & "darwin-amd64",
      sha256 = "1f83852ec37fbe3ba12364c64fd070ac3b7ea233c61e81cd076d54f0a2c932bf",
      archiveType = "raw",
      executablePath = "ctop",
      version = CtopInterfaceVersion,
      packageId = "ctop@" & CtopInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:ctop@" & CtopInterfaceVersion &
        ":macos-x86_64:sha256:1f83852ec37fbe3ba12364c64fd070ac3b7ea233c61e81cd076d54f0a2c932bf"

    tarball url = CtopReleaseBase & "windows-amd64",
      sha256 = "77a980cbd716e63fc6b3ca9ec8c78d5e602c3d02e88d4a7613033dd4caeda5a7",
      archiveType = "raw",
      executablePath = "ctop.exe",
      version = CtopInterfaceVersion,
      packageId = "ctop@" & CtopInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:ctop@" & CtopInterfaceVersion &
        ":windows-x86_64:sha256:77a980cbd716e63fc6b3ca9ec8c78d5e602c3d02e88d4a7613033dd4caeda5a7"
