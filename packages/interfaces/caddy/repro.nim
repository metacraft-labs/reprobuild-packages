## caddy -- the web server with automatic HTTPS (caddyserver/caddy).
##
## Provisioned from upstream's release archives for 2.11.9
## (https://github.com/caddyserver/caddy/releases/tag/v2.11.9). The
## from-source recipe `packages/source/caddy` builds the same release from
## upstream's source tarball: an alternative realization of this package,
## not a second package.
##
## ## Realizations
##
## * Linux x86_64 and aarch64: `caddy_2.11.9_linux_<arch>.tar.gz`.
## * macOS x86_64 and aarch64: `caddy_2.11.9_mac_<arch>.tar.gz`.
## * Windows x86_64 and aarch64: `caddy_2.11.9_windows_<arch>.zip`.
##
## Every archive holds `caddy` (`caddy.exe` on Windows) at its root beside
## `LICENSE` and `README.md`, so nothing is stripped. Upstream builds them
## with cgo off and the build tags `nobadger`, `nomysql` and `nopgx`; the
## Linux builds are static.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## ## Digests
##
## Upstream publishes SHA-512 digests only (`caddy_2.11.9_checksums.txt`,
## signed with Sigstore; the signature was not checked). Each archive was
## downloaded on 2026-12-10, its SHA-512 matched that file, and the SHA-256
## below was computed over those same downloaded bytes. Not built here:
## these are upstream's prebuilt archives. The Linux x86_64 executable
## answered `caddy --version` with `v2.11.9
## h1:bhZtcRKQOq0fuLvEgCdPYvUxXyGn9kzjG4lh2332DTE=`.

import repro_project_dsl

const
  CaddyVersion = "2.11.9"
  CaddyBase = "https://github.com/caddyserver/caddy/releases/download/v" &
    CaddyVersion & "/caddy_" & CaddyVersion & "_"

package caddy:
  provisioning:
    tarball url = CaddyBase & "linux_amd64.tar.gz",
      sha256 = "5b8cb7faf8726a2028ad96a66e54e6e81e8f361bc6175e5d22bbd997cc5177fb",
      archiveType = "tar.gz",
      executablePath = "caddy",
      packageId = "caddy@" & CaddyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":linux-x86_64:sha256:5b8cb7faf8726a2028ad96a66e54e6e81e8f361bc6175e5d22bbd997cc5177fb",
      version = CaddyVersion

    tarball url = CaddyBase & "linux_arm64.tar.gz",
      sha256 = "5e377cff994fc9362a6fcf695c53f226cfca3a3ef85bd3a3687cf252d6310165",
      archiveType = "tar.gz",
      executablePath = "caddy",
      packageId = "caddy@" & CaddyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":linux-aarch64:sha256:5e377cff994fc9362a6fcf695c53f226cfca3a3ef85bd3a3687cf252d6310165",
      version = CaddyVersion

    tarball url = CaddyBase & "mac_amd64.tar.gz",
      sha256 = "22af256a2cc45606f6bfa8786cd89130529331319665926f4e972234a658fb30",
      archiveType = "tar.gz",
      executablePath = "caddy",
      packageId = "caddy@" & CaddyVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":macos-x86_64:sha256:22af256a2cc45606f6bfa8786cd89130529331319665926f4e972234a658fb30",
      version = CaddyVersion

    tarball url = CaddyBase & "mac_arm64.tar.gz",
      sha256 = "d075afc620376679a77b453399bf7ada264cab3280b2833e4ed1372abc0c1c13",
      archiveType = "tar.gz",
      executablePath = "caddy",
      packageId = "caddy@" & CaddyVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":macos-aarch64:sha256:d075afc620376679a77b453399bf7ada264cab3280b2833e4ed1372abc0c1c13",
      version = CaddyVersion

    tarball url = CaddyBase & "windows_amd64.zip",
      sha256 = "ad93112d335ee687100c4c9f11bced16ca590377976b7fe7883882b9e797e472",
      archiveType = "zip",
      executablePath = "caddy.exe",
      packageId = "caddy@" & CaddyVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":windows-x86_64:sha256:ad93112d335ee687100c4c9f11bced16ca590377976b7fe7883882b9e797e472",
      version = CaddyVersion

    tarball url = CaddyBase & "windows_arm64.zip",
      sha256 = "bdf5fa34e7f3646ee04f59634d66cbcbfa39516f08108d8661ff3ceb3913a0c7",
      archiveType = "zip",
      executablePath = "caddy.exe",
      packageId = "caddy@" & CaddyVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:caddy@" & CaddyVersion &
        ":windows-aarch64:sha256:bdf5fa34e7f3646ee04f59634d66cbcbfa39516f08108d8661ff3ceb3913a0c7",
      version = CaddyVersion
