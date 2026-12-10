## restic -- the fast, secure, efficient backup program (restic/restic).
##
## Provisioned from upstream's release archive for 0.20.0
## (https://github.com/restic/restic/releases/tag/v0.20.0) where one fits,
## and built from source elsewhere: the from-source recipe
## `packages/source/restic` builds the same release from upstream's source
## tarball, an alternative realization of this package, not a second
## package.
##
## ## Realizations
##
## * Windows x86_64: `restic_0.20.0_windows_amd64.zip`. It holds one file,
##   `restic_0.20.0_windows_amd64.exe`, at its root, so nothing is stripped
##   and `executableAlias` places a `restic.exe` copy beside it: the
##   realized prefix goes on PATH as a directory, and every consumer invokes
##   the program as `restic`.
##
## Upstream publishes its Linux and macOS builds (and every other
## non-Windows one) as bare bzip2-compressed executables,
## `restic_0.20.0_<os>_<arch>.bz2`: one compressed file, not a tar
## archive. No archive type of the tarball realization takes that shape
## (`raw` would place the compressed bytes themselves), so there is no
## archive arm for Linux or macOS; those platforms reach restic through the
## from-source recipe. Upstream publishes no Windows arm64 build.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## ## Digests
##
## The SHA-256 below is upstream's own, from the release's `SHA256SUMS`
## (signed beside it as `SHA256SUMS.asc`; the signature was not checked).
## The archive was downloaded on 2026-12-10 and matched it. Not built here:
## this is upstream's prebuilt archive. The Linux x86_64 build (the `.bz2`,
## decompressed by hand, which is not a realization) answered
## `restic version` with `restic 0.20.0 compiled with go1.27.4 on
## linux/amd64`; restic has no `--version` flag.

import repro_project_dsl

const
  ResticVersion = "0.20.0"
  ResticBase = "https://github.com/restic/restic/releases/download/v" &
    ResticVersion & "/restic_" & ResticVersion & "_"

package restic:
  provisioning:
    tarball url = ResticBase & "windows_amd64.zip",
      sha256 = "bba9061c3dce081701ab353ec8cb73a78be73b71a538aad560f2d1067602b7fe",
      archiveType = "zip",
      executablePath = "restic_" & ResticVersion & "_windows_amd64.exe",
      executableAlias = "restic.exe",
      packageId = "restic@" & ResticVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:restic@" & ResticVersion &
        ":windows-x86_64:sha256:bba9061c3dce081701ab353ec8cb73a78be73b71a538aad560f2d1067602b7fe",
      version = ResticVersion
