## syncthing -- continuous peer-to-peer file synchronization
## (syncthing/syncthing).
##
## Provisioned from upstream's release archives for 2.2.0
## (https://github.com/syncthing/syncthing/releases/tag/v2.2.0). The
## from-source recipe `packages/source/syncthing` builds the same release
## from upstream's source tarball: an alternative realization of this
## package, not a second package.
##
## ## Realizations
##
## * Linux x86_64 and aarch64: `syncthing-linux-<arch>-v2.2.0.tar.gz`.
## * macOS x86_64 and aarch64: `syncthing-macos-<arch>-v2.2.0.zip`.
##   Upstream also publishes a `macos-universal` zip of the same program;
##   the per-architecture ones are pinned, like every other platform here.
## * Windows x86_64 and aarch64: `syncthing-windows-<arch>-v2.2.0.zip`.
##
## Every archive holds `syncthing` (`syncthing.exe` on Windows) beside its
## documentation and service files under one `syncthing-<os>-<arch>-v2.2.0/`
## directory, which `stripComponents = 1` removes. The other two programs
## the release publishes, the discovery server `stdiscosrv` and the relay
## server `strelaysrv`, ship in archives of their own and are not part of
## this package.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## ## Digests
##
## Each SHA-256 below is upstream's own, from the release's
## `sha256sum.txt.asc` (a clearsigned list; the signature was not checked).
## Each archive was downloaded on 2026-12-10 and matched it. Not built here:
## these are upstream's prebuilt archives. The Linux x86_64 executable
## answered `syncthing --version` with `syncthing v2.2.0 "Hafnium Hornet"
## (go1.27.4 linux-amd64) builder@github.syncthing.net 2026-12-08 09:51:34
## UTC`.

import repro_project_dsl

const
  SyncthingVersion = "2.2.0"
  SyncthingBase = "https://github.com/syncthing/syncthing/releases/download/v" &
    SyncthingVersion & "/syncthing-"

package syncthing:
  provisioning:
    tarball url = SyncthingBase & "linux-amd64-v" & SyncthingVersion & ".tar.gz",
      sha256 = "7482a95771c7ac7adf1b59dd1c471ca11ab54387c35557a209d09a7b363dcda4",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "syncthing",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":linux-x86_64:sha256:7482a95771c7ac7adf1b59dd1c471ca11ab54387c35557a209d09a7b363dcda4",
      version = SyncthingVersion

    tarball url = SyncthingBase & "linux-arm64-v" & SyncthingVersion & ".tar.gz",
      sha256 = "b318c3e4952685cc339587a5039a704e5f6c74fe39dd734b5623306f83ae4a36",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "syncthing",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":linux-aarch64:sha256:b318c3e4952685cc339587a5039a704e5f6c74fe39dd734b5623306f83ae4a36",
      version = SyncthingVersion

    tarball url = SyncthingBase & "macos-amd64-v" & SyncthingVersion & ".zip",
      sha256 = "dbeed9ad6030fa4c1fbc8dd4871dd212711846346193e3ba8ff639575f60962f",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "syncthing",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":macos-x86_64:sha256:dbeed9ad6030fa4c1fbc8dd4871dd212711846346193e3ba8ff639575f60962f",
      version = SyncthingVersion

    tarball url = SyncthingBase & "macos-arm64-v" & SyncthingVersion & ".zip",
      sha256 = "03b1a6e64ee32d953d3f4739e6e5134eb8ad6595045a55c1961427e47f3b73c4",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "syncthing",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":macos-aarch64:sha256:03b1a6e64ee32d953d3f4739e6e5134eb8ad6595045a55c1961427e47f3b73c4",
      version = SyncthingVersion

    tarball url = SyncthingBase & "windows-amd64-v" & SyncthingVersion & ".zip",
      sha256 = "b1d231de3656f3f0160f0cac88c6652da8e568827971a7b418b2c07de3184315",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "syncthing.exe",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":windows-x86_64:sha256:b1d231de3656f3f0160f0cac88c6652da8e568827971a7b418b2c07de3184315",
      version = SyncthingVersion

    tarball url = SyncthingBase & "windows-arm64-v" & SyncthingVersion & ".zip",
      sha256 = "d33583e0184a0fbbd0756985f8c521fb488c0a3edacebc0b54ae1e9d0a3e7647",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "syncthing.exe",
      packageId = "syncthing@" & SyncthingVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:syncthing@" & SyncthingVersion &
        ":windows-aarch64:sha256:d33583e0184a0fbbd0756985f8c521fb488c0a3edacebc0b54ae1e9d0a3e7647",
      version = SyncthingVersion
