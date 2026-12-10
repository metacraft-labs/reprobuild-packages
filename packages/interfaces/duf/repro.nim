## duf -- disk usage and free space, a friendlier `df` (muesli/duf).
##
## Version 0.9.1, the latest upstream release and the version the pinned
## nixpkgs carries. The from-source recipe `packages/source/duf` builds the
## same release.
##
## The release assets are upstream's GoReleaser archives: a `tar.gz` per
## Unix platform and a `zip` for Windows, each holding the executable and
## the `duf.1` man page at its root, so nothing is stripped. They are static,
## cgo-free builds. Each SHA-256 below is the one upstream publishes in the
## release's `checksums.txt`, and matches the bytes downloaded (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DufInterfaceVersion = "0.9.1"
  DufReleaseBase = "https://github.com/muesli/duf/releases/download/v" &
    DufInterfaceVersion & "/duf_" & DufInterfaceVersion & "_"

package duf:
  provisioning:
    nixPackage "nixpkgs#duf", executablePath = "bin/duf",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DufReleaseBase & "linux_x86_64.tar.gz",
      sha256 = "5add851e7062c5e56939abb664705e4d14fa2d06289490aff31d51f153832de7",
      archiveType = "tar.gz",
      executablePath = "duf",
      version = DufInterfaceVersion,
      packageId = "duf@" & DufInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:duf@" & DufInterfaceVersion &
        ":linux-x86_64:sha256:5add851e7062c5e56939abb664705e4d14fa2d06289490aff31d51f153832de7"

    tarball url = DufReleaseBase & "linux_arm64.tar.gz",
      sha256 = "22ea0ad29f6610bf443aa351e600de97e47a9b380ef58316606a84bb8f595216",
      archiveType = "tar.gz",
      executablePath = "duf",
      version = DufInterfaceVersion,
      packageId = "duf@" & DufInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:duf@" & DufInterfaceVersion &
        ":linux-aarch64:sha256:22ea0ad29f6610bf443aa351e600de97e47a9b380ef58316606a84bb8f595216"

    tarball url = DufReleaseBase & "darwin_x86_64.tar.gz",
      sha256 = "e3384519b0055c904b7352b55cd81bd101f5dd94dab1195a72880bddca7c2aaf",
      archiveType = "tar.gz",
      executablePath = "duf",
      version = DufInterfaceVersion,
      packageId = "duf@" & DufInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:duf@" & DufInterfaceVersion &
        ":macos-x86_64:sha256:e3384519b0055c904b7352b55cd81bd101f5dd94dab1195a72880bddca7c2aaf"

    tarball url = DufReleaseBase & "darwin_arm64.tar.gz",
      sha256 = "512ba0ff3585bb8c65841de557a4c4b8712332db005dc952fa98d373a05d01df",
      archiveType = "tar.gz",
      executablePath = "duf",
      version = DufInterfaceVersion,
      packageId = "duf@" & DufInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:duf@" & DufInterfaceVersion &
        ":macos-aarch64:sha256:512ba0ff3585bb8c65841de557a4c4b8712332db005dc952fa98d373a05d01df"

    tarball url = DufReleaseBase & "windows_x86_64.zip",
      sha256 = "503934be81f847d9ddb1b739834217480633435ad16515dd199e372c0b2e1afc",
      archiveType = "zip",
      executablePath = "duf.exe",
      version = DufInterfaceVersion,
      packageId = "duf@" & DufInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:duf@" & DufInterfaceVersion &
        ":windows-x86_64:sha256:503934be81f847d9ddb1b739834217480633435ad16515dd199e372c0b2e1afc"
