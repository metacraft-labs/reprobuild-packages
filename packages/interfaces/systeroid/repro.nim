## systeroid -- a `sysctl` replacement that also explains what each kernel
## parameter does (orhun/systeroid). It installs two commands: `systeroid`,
## which reads and writes parameters under `/proc/sys` as `sysctl` does, and
## `systeroid-tui`, a terminal UI for browsing and changing them.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Linux only:
## the parameters it manages are the running kernel's `/proc/sys` tree.
##
## Version 0.4.6, the newest release, which `packages/source/systeroid` also
## builds from source -- an alternative realization of one package, not a
## second package.
##
## * Linux x86_64: upstream's static `x86_64-unknown-linux-musl` build, the
##   `_all-features` archive (the TUI's one optional feature, clipboard
##   support, is a default one, so this is also what a default build
##   produces). The tar.gz holds both executables under a
##   `systeroid-0.4.6/` directory, beside their man pages; `stripComponents
##   = 1` removes the directory.
##
## Only the Linux x86_64 archive is pinned here.
##
## Upstream publishes a SHA-512 file beside the archive
## (`systeroid-0.4.6-x86_64-unknown-linux-musl_all-features.tar.gz.sha512`).
## The SHA-256 below was computed over the downloaded archive, whose SHA-512
## matched upstream's file (2026-12-10). The archive's executables were not
## run.

import repro_project_dsl

const
  SysteroidVersion = "0.4.6"
  SysteroidBase = "https://github.com/orhun/systeroid/releases/download/v" &
    SysteroidVersion & "/systeroid-" & SysteroidVersion & "-"

package systeroid:
  provisioning:
    tarball url = SysteroidBase &
        "x86_64-unknown-linux-musl_all-features.tar.gz",
      sha256 = "54694825a0f17933e10fcb688f9790a53fa678d1bbb371eaed2c708a2b6a6ccb",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "systeroid",
      extraExecutable = "systeroid-tui",
      packageId = "systeroid@" & SysteroidVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:systeroid@" & SysteroidVersion &
        ":linux-x86_64:sha256:54694825a0f17933e10fcb688f9790a53fa678d1bbb371eaed2c708a2b6a6ccb",
      version = SysteroidVersion
