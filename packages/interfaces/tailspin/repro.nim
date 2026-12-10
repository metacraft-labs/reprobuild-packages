## tailspin -- tailspin, the log file highlighter (bensadeh/tailspin). Its
## command is `tspin`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/tailspin` builds it from the crates.io
## release, and the nixpkgs attribute of the same name is `tailspin`.
##
## The Linux x86_64 archive is upstream's own for 7.0.0, as its
## `ReleaseStaticBinaries.yml` workflow names it:
## `tailspin-x86_64-unknown-linux-musl.tar.gz`, a static musl build holding
## `tspin` at the archive's root, so nothing is stripped. Upstream publishes
## no checksum file beside it, so the SHA-256 below was computed over the
## bytes downloaded from that URL (2026-12-10). That binary was run and
## reports `tspin 7.0.0`. Only the Linux x86_64 arm is pinned here.

import repro_project_dsl

const
  TailspinArchiveVersion = "7.0.0"
  TailspinReleaseBase = "https://github.com/bensadeh/tailspin/releases/download/" &
    TailspinArchiveVersion & "/tailspin-"

package tailspin:
  provisioning:
    tarball url = TailspinReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "f2de9268dc24811908e63a170507d860ac90c7f6a2f1937f59e5cca78cef21a2",
      archiveType = "tar.gz",
      executablePath = "tspin",
      packageId = "tailspin@" & TailspinArchiveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tailspin@" & TailspinArchiveVersion &
        ":linux-x86_64:sha256:f2de9268dc24811908e63a170507d860ac90c7f6a2f1937f59e5cca78cef21a2"
