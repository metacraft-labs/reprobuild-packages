## gron -- flattens JSON into discrete assignments so `grep` and `diff` work
## on it, and `gron --ungron` turns the result back into JSON
## (tomnomnom/gron).
##
## Version 0.7.1, the latest upstream release and the version the pinned
## nixpkgs carries. The from-source recipe `packages/source/gron` builds the
## same release.
##
## The release assets are upstream's own: one `.tgz` per Unix platform and a
## `.zip` for Windows, each holding the bare `gron` (`gron.exe`) at its root,
## so nothing is stripped. Upstream publishes no checksum file, so each
## SHA-256 below was computed over the bytes downloaded from the release
## (2026-12-10). Upstream's release script runs a plain `go build`, so these
## binaries report `gron version dev`; the from-source recipe stamps the
## release version instead.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GronInterfaceVersion = "0.7.1"
  GronReleaseBase = "https://github.com/tomnomnom/gron/releases/download/v" &
    GronInterfaceVersion & "/gron-"

package gron:
  provisioning:
    nixPackage "nixpkgs#gron", executablePath = "bin/gron",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GronReleaseBase & "linux-amd64-" & GronInterfaceVersion & ".tgz",
      sha256 = "ca0335826b02b044fa05d7e951521e45c6ced1c381a73ed5803450088e18bf22",
      archiveType = "tar.gz",
      executablePath = "gron",
      version = GronInterfaceVersion,
      packageId = "gron@" & GronInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gron@" & GronInterfaceVersion &
        ":linux-x86_64:sha256:ca0335826b02b044fa05d7e951521e45c6ced1c381a73ed5803450088e18bf22"

    tarball url = GronReleaseBase & "linux-arm64-" & GronInterfaceVersion & ".tgz",
      sha256 = "5d1d4764723a0f768d9ddef0685a052f564c8bbf5e475382342faf4224a07d80",
      archiveType = "tar.gz",
      executablePath = "gron",
      version = GronInterfaceVersion,
      packageId = "gron@" & GronInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:gron@" & GronInterfaceVersion &
        ":linux-aarch64:sha256:5d1d4764723a0f768d9ddef0685a052f564c8bbf5e475382342faf4224a07d80"

    tarball url = GronReleaseBase & "darwin-amd64-" & GronInterfaceVersion & ".tgz",
      sha256 = "59034d4aa883c5815784b290567d104669a51f20eaf97f1d8baa4f74e22047d6",
      archiveType = "tar.gz",
      executablePath = "gron",
      version = GronInterfaceVersion,
      packageId = "gron@" & GronInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:gron@" & GronInterfaceVersion &
        ":macos-x86_64:sha256:59034d4aa883c5815784b290567d104669a51f20eaf97f1d8baa4f74e22047d6"

    tarball url = GronReleaseBase & "darwin-arm64-" & GronInterfaceVersion & ".tgz",
      sha256 = "1b9b987c6ead684a992db91b7a32fd15ef946013dfabfe84d00b2fa6f55d7182",
      archiveType = "tar.gz",
      executablePath = "gron",
      version = GronInterfaceVersion,
      packageId = "gron@" & GronInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:gron@" & GronInterfaceVersion &
        ":macos-aarch64:sha256:1b9b987c6ead684a992db91b7a32fd15ef946013dfabfe84d00b2fa6f55d7182"

    tarball url = GronReleaseBase & "windows-amd64-" & GronInterfaceVersion & ".zip",
      sha256 = "5ed427a4a504d8e03a1770b71d4ad16a3764179e085b5ae84e51a57b299f300d",
      archiveType = "zip",
      executablePath = "gron.exe",
      version = GronInterfaceVersion,
      packageId = "gron@" & GronInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:gron@" & GronInterfaceVersion &
        ":windows-x86_64:sha256:5ed427a4a504d8e03a1770b71d4ad16a3764179e085b5ae84e51a57b299f300d"
