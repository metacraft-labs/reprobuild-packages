## d2 -- the D2 diagram language (d2lang/d2): text to diagrams.
##
## The canonical identity of the package. `d2` compiles a `.d2` file into a
## diagram; `d2 in.d2 out.svg` writes SVG.
##
## ## Realizations
##
## * Nix: nixpkgs' `d2` attribute at the canonical pin, which carries 0.7.1.
##   The archives below and the source recipe are 0.11.0, so the Nix
##   realization lags them.
## * Upstream's release archives for 0.11.0
##   (https://github.com/d2lang/d2/releases/tag/v0.11.0), named
##   `d2-v0.11.0-<os>-<arch>.tar.gz` for linux, macos and windows on amd64
##   and arm64. Each holds `bin/d2` (`bin/d2.exe` on Windows) under
##   `d2-v0.11.0/`, which `stripComponents = 1` removes. Upstream builds them
##   with cgo off, so the Linux executables are static.
## * Source: `packages/source/d2`, built with the same flags as the archives.
##
## Every archive arm declares its `version`, because the engine offers an
## arm without one to unranged uses only.
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release and matches the `SHA256SUMS` file upstream publishes with
## the release (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  D2Version = "0.11.0"
  D2Base = "https://github.com/d2lang/d2/releases/download/v" & D2Version &
    "/d2-v" & D2Version

package d2:
  provisioning:
    nixPackage "nixpkgs#d2", executablePath = "bin/d2",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = D2Base & "-linux-amd64.tar.gz",
      sha256 = "ea30b3d25ff70632f54f57d53970c8e782d50ae5448f3328897feea1fc280460",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2",
      packageId = "d2@" & D2Version,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:d2@" & D2Version &
        ":linux-x86_64:sha256:ea30b3d25ff70632f54f57d53970c8e782d50ae5448f3328897feea1fc280460",
      version = D2Version

    tarball url = D2Base & "-linux-arm64.tar.gz",
      sha256 = "8720aed8dde8b69508fb6d4dd860db1788bf22732cd2e08c127c1e7cdff59d8e",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2",
      packageId = "d2@" & D2Version,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:d2@" & D2Version &
        ":linux-aarch64:sha256:8720aed8dde8b69508fb6d4dd860db1788bf22732cd2e08c127c1e7cdff59d8e",
      version = D2Version

    tarball url = D2Base & "-macos-amd64.tar.gz",
      sha256 = "bc9c3629aa76873f99049e6e2b82302856b2f99f44db8ddeaec3bb4a11d9994b",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2",
      packageId = "d2@" & D2Version,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:d2@" & D2Version &
        ":macos-x86_64:sha256:bc9c3629aa76873f99049e6e2b82302856b2f99f44db8ddeaec3bb4a11d9994b",
      version = D2Version

    tarball url = D2Base & "-macos-arm64.tar.gz",
      sha256 = "d36b9d028b62578224aae55c102a1919ef9dc77fb404723e488456aebafa676b",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2",
      packageId = "d2@" & D2Version,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:d2@" & D2Version &
        ":macos-aarch64:sha256:d36b9d028b62578224aae55c102a1919ef9dc77fb404723e488456aebafa676b",
      version = D2Version

    tarball url = D2Base & "-windows-amd64.tar.gz",
      sha256 = "a6a0c400a561bd10d4cecea772a3f61b301314ff5b22714de36a1073e50a2440",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2.exe",
      packageId = "d2@" & D2Version,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:d2@" & D2Version &
        ":windows-x86_64:sha256:a6a0c400a561bd10d4cecea772a3f61b301314ff5b22714de36a1073e50a2440",
      version = D2Version

    tarball url = D2Base & "-windows-arm64.tar.gz",
      sha256 = "48f9d0223d96d818316d22219870cccf2db93cd68e488103b29142ac89319b2d",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/d2.exe",
      packageId = "d2@" & D2Version,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:d2@" & D2Version &
        ":windows-aarch64:sha256:48f9d0223d96d818316d22219870cccf2db93cd68e488103b29142ac89319b2d",
      version = D2Version
