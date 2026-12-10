## grpcurl -- curl for gRPC: calls a gRPC server's methods from the command
## line with JSON request bodies, and lists and describes its services from
## server reflection, proto sources or protoset files
## (fullstorydev/grpcurl).
##
## Version 1.9.4, the latest upstream release. The pinned nixpkgs carries
## 1.9.3, one release behind the archives below, so its realization reports
## the older version. The from-source recipe `packages/source/grpcurl`
## builds 1.9.4.
##
## The release assets are upstream's GoReleaser archives, which name macOS
## `osx` and amd64 `x86_64`: a `tar.gz` per Unix platform and a `zip` for
## Windows, each holding the executable at its root beside the licence, so
## nothing is stripped. They are static, cgo-free builds stamped `v1.9.4`.
## Each SHA-256 below is the one upstream publishes in the release's
## `grpcurl_1.9.4_checksums.txt`, and matches the bytes downloaded
## (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GrpcurlInterfaceVersion = "1.9.4"
  GrpcurlReleaseBase =
    "https://github.com/fullstorydev/grpcurl/releases/download/v" &
    GrpcurlInterfaceVersion & "/grpcurl_" & GrpcurlInterfaceVersion & "_"

package grpcurl:
  provisioning:
    nixPackage "nixpkgs#grpcurl", executablePath = "bin/grpcurl",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GrpcurlReleaseBase & "linux_x86_64.tar.gz",
      sha256 = "97e13d58d2733a0e62cd2571d1d5f0c02823f0d25282f08bddedf1ad9c5d1736",
      archiveType = "tar.gz",
      executablePath = "grpcurl",
      version = GrpcurlInterfaceVersion,
      packageId = "grpcurl@" & GrpcurlInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:grpcurl@" & GrpcurlInterfaceVersion &
        ":linux-x86_64:sha256:97e13d58d2733a0e62cd2571d1d5f0c02823f0d25282f08bddedf1ad9c5d1736"

    tarball url = GrpcurlReleaseBase & "linux_arm64.tar.gz",
      sha256 = "ad66227d90631da5428b4a5ccf28d63846f0f15649d8b2367df044a59edbb617",
      archiveType = "tar.gz",
      executablePath = "grpcurl",
      version = GrpcurlInterfaceVersion,
      packageId = "grpcurl@" & GrpcurlInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:grpcurl@" & GrpcurlInterfaceVersion &
        ":linux-aarch64:sha256:ad66227d90631da5428b4a5ccf28d63846f0f15649d8b2367df044a59edbb617"

    tarball url = GrpcurlReleaseBase & "osx_x86_64.tar.gz",
      sha256 = "0c1b24a82097862027af6abe88f362db73e4846859a3ceda2dd466e4dc971a06",
      archiveType = "tar.gz",
      executablePath = "grpcurl",
      version = GrpcurlInterfaceVersion,
      packageId = "grpcurl@" & GrpcurlInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:grpcurl@" & GrpcurlInterfaceVersion &
        ":macos-x86_64:sha256:0c1b24a82097862027af6abe88f362db73e4846859a3ceda2dd466e4dc971a06"

    tarball url = GrpcurlReleaseBase & "osx_arm64.tar.gz",
      sha256 = "e0df111350acf8ee38f453f4e97e0474cfe1a987ee0c368ebe5383e6a4bccf25",
      archiveType = "tar.gz",
      executablePath = "grpcurl",
      version = GrpcurlInterfaceVersion,
      packageId = "grpcurl@" & GrpcurlInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:grpcurl@" & GrpcurlInterfaceVersion &
        ":macos-aarch64:sha256:e0df111350acf8ee38f453f4e97e0474cfe1a987ee0c368ebe5383e6a4bccf25"

    tarball url = GrpcurlReleaseBase & "windows_x86_64.zip",
      sha256 = "412dbe98dc6f3fddfbdc15db061768495d3b4c6ee24de998c83c36f79857680d",
      archiveType = "zip",
      executablePath = "grpcurl.exe",
      version = GrpcurlInterfaceVersion,
      packageId = "grpcurl@" & GrpcurlInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:grpcurl@" & GrpcurlInterfaceVersion &
        ":windows-x86_64:sha256:412dbe98dc6f3fddfbdc15db061768495d3b4c6ee24de998c83c36f79857680d"
