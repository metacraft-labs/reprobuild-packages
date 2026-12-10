## superfile -- a terminal file manager with tabs, panels and a preview
## pane (https://github.com/yorukot/superfile). Its command is `spf`.
##
## ## Realizations
##
## Upstream's Linux x86_64 release archive for 1.6.1
## (https://github.com/yorukot/superfile/releases/tag/v1.6.1),
## `superfile-linux-v1.6.1-amd64.tar.gz`. It stores the one executable as
## `./dist/superfile-linux-v1.6.1-amd64/spf`; `stripComponents = 3`
## removes `.`, `dist` and the versioned directory (the archive is unpacked
## by GNU tar, whose `--strip-components` counts the leading `.`), so `spf`
## lands at the root. The binary is statically linked: upstream builds its
## Linux targets with `CGO_ENABLED=0`. The archives upstream publishes for
## other platforms are not pinned here.
##
## Upstream publishes no checksum beside the archives, so the SHA-256 below
## was computed over the archive downloaded from the GitHub release
## (2026-12-10); the extracted `spf --version` reports
## `superfile version v1.6.1`.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The from-source realization, at the same version, is
## `packages/source/superfile`.

import repro_project_dsl

const
  SuperfileVersion = "1.6.1"
  SuperfileLinuxX64Url =
    "https://github.com/yorukot/superfile/releases/download/v" &
    SuperfileVersion & "/superfile-linux-v" & SuperfileVersion &
    "-amd64.tar.gz"

package superfile:
  provisioning:
    tarball url = SuperfileLinuxX64Url,
      sha256 = "2ab6872fee8fb2d6d120503f964cc693cf5ce328afedbe3988729593870c570e",
      archiveType = "tar.gz",
      stripComponents = 3,
      executablePath = "spf",
      packageId = "superfile@" & SuperfileVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:superfile@" & SuperfileVersion &
        ":linux-x86_64:sha256:2ab6872fee8fb2d6d120503f964cc693cf5ce328afedbe3988729593870c570e",
      version = SuperfileVersion
