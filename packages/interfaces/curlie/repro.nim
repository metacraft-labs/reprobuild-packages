## curlie -- curl with HTTPie's ease of use: it runs `curl` with the
## arguments it is given, translates HTTPie-style request items
## (`Header:value`, `name=value`, `name:=json`) into curl options, and
## pretty-prints the headers and the JSON body (rs/curlie).
##
## curlie is a front end. Every request is made by the `curl` it finds on
## `PATH` at run time, and none of the realizations below carries one: the
## from-source recipe declares the catalog's `curl` as its run-time
## dependency, as upstream's own deb and rpm packages do.
##
## Version 1.8.2, the latest upstream release and the version the pinned
## nixpkgs carries. The from-source recipe `packages/source/curlie` builds
## the same release.
##
## The release assets are upstream's GoReleaser archives: a `tar.gz` per Unix
## platform and a `zip` for Windows, each holding the executable at its root
## beside the licence and readme, so nothing is stripped. They are static,
## cgo-free builds. Each SHA-256 below is the one upstream publishes in the
## release's `curlie_1.8.2_checksums.txt`, which the release workflow signs
## with cosign, and matches the bytes downloaded (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CurlieInterfaceVersion = "1.8.2"
  CurlieReleaseBase = "https://github.com/rs/curlie/releases/download/v" &
    CurlieInterfaceVersion & "/curlie_" & CurlieInterfaceVersion & "_"

package curlie:
  provisioning:
    nixPackage "nixpkgs#curlie", executablePath = "bin/curlie",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CurlieReleaseBase & "linux_amd64.tar.gz",
      sha256 = "033d39a06d7a4320f923c49b488b89ec415c1901413ae85d26b9f7a09b38f1a1",
      archiveType = "tar.gz",
      executablePath = "curlie",
      version = CurlieInterfaceVersion,
      packageId = "curlie@" & CurlieInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:curlie@" & CurlieInterfaceVersion &
        ":linux-x86_64:sha256:033d39a06d7a4320f923c49b488b89ec415c1901413ae85d26b9f7a09b38f1a1"

    tarball url = CurlieReleaseBase & "linux_arm64.tar.gz",
      sha256 = "570d505ad08e51ffe98e2ee39ee969cb340e846bc17a10ed2e4ba7a5e9d64c1a",
      archiveType = "tar.gz",
      executablePath = "curlie",
      version = CurlieInterfaceVersion,
      packageId = "curlie@" & CurlieInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:curlie@" & CurlieInterfaceVersion &
        ":linux-aarch64:sha256:570d505ad08e51ffe98e2ee39ee969cb340e846bc17a10ed2e4ba7a5e9d64c1a"

    tarball url = CurlieReleaseBase & "darwin_amd64.tar.gz",
      sha256 = "2c3493a39a0e07beed52a97db643995f32511fd3bab4a831e27ca8cbb1f06ad7",
      archiveType = "tar.gz",
      executablePath = "curlie",
      version = CurlieInterfaceVersion,
      packageId = "curlie@" & CurlieInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:curlie@" & CurlieInterfaceVersion &
        ":macos-x86_64:sha256:2c3493a39a0e07beed52a97db643995f32511fd3bab4a831e27ca8cbb1f06ad7"

    tarball url = CurlieReleaseBase & "darwin_arm64.tar.gz",
      sha256 = "6501b25208c0edad5b3e1dbfaaa4cc963cccd1245d4c7d36b30b61607d0ae260",
      archiveType = "tar.gz",
      executablePath = "curlie",
      version = CurlieInterfaceVersion,
      packageId = "curlie@" & CurlieInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:curlie@" & CurlieInterfaceVersion &
        ":macos-aarch64:sha256:6501b25208c0edad5b3e1dbfaaa4cc963cccd1245d4c7d36b30b61607d0ae260"

    tarball url = CurlieReleaseBase & "windows_amd64.zip",
      sha256 = "c9c722de200518bdde66ac1211fc10633fc21448dea90cb1f16e4f485a47fb56",
      archiveType = "zip",
      executablePath = "curlie.exe",
      version = CurlieInterfaceVersion,
      packageId = "curlie@" & CurlieInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:curlie@" & CurlieInterfaceVersion &
        ":windows-x86_64:sha256:c9c722de200518bdde66ac1211fc10633fc21448dea90cb1f16e4f485a47fb56"
