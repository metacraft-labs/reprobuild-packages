## gotop -- gotop, the terminal graphical activity monitor written in Go
## (the maintained xxxserxxx fork of the archived cjbassi/gotop).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/gotop`; without either
## realization a profile naming the package is realized from the host (PATH)
## or reported missing.
##
## The archive realization is upstream's own Linux x86_64 build of v4.2.0,
## `gotop_v4.2.0_linux_amd64.tgz`: one static executable, `gotop`, at the
## root of the archive, so nothing is stripped. Upstream also attaches
## arm64, armv5-7, 386, macOS, Windows and FreeBSD builds to the release;
## only Linux x86_64 is declared here. Upstream publishes no checksum file,
## so the SHA-256 below was computed over the archive downloaded from the
## release on 2026-12-10 (3,041,686 bytes); it equals the `x86_64` digest
## of the Arch User Repository's `gotop-bin` package.

import repro_project_dsl

const
  GotopVersion = "4.2.0"
  GotopBase = "https://github.com/xxxserxxx/gotop/releases/download/v" &
    GotopVersion & "/gotop_v" & GotopVersion & "_"

package gotop:
  provisioning:
    tarball url = GotopBase & "linux_amd64.tgz",
      sha256 = "7dbf3619f07b82a8a6145dce7ad8149067550dd950e4f2ca54208b45380394b7",
      archiveType = "tar.gz",
      executablePath = "gotop",
      packageId = "gotop@" & GotopVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gotop@" & GotopVersion &
        ":linux-x86_64:sha256:7dbf3619f07b82a8a6145dce7ad8149067550dd950e4f2ca54208b45380394b7",
      version = GotopVersion
