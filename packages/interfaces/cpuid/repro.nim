## cpuid -- cpuid, the x86 CPUID dumper and decoder.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/cpuid` builds it. The nixpkgs attribute of the same
## program is `cpuid`.
##
## Realization (Linux x86_64): upstream's own binary archive for 20260503.
## It holds `cpuid-20260503/` with a static, stripped `cpuid` and the two
## manual pages; the `cpuinfo2cpuid` script is only in the source tarball.
## Upstream publishes no checksum file. The SHA-256 below was computed over
## the archive downloaded for this module (2026-12-10). The program was not
## run here; its ELF header names a static x86-64 executable.

import repro_project_dsl

const
  CpuidVersion = "20260503"
  CpuidLinuxX8664Sha256 =
    "bc5c1d1c9d7959d0ad76e86425e348c2ab53056ab8bf84fc49998f06d0594325"

package cpuid:
  provisioning:
    tarball url = "https://www.etallen.com/cpuid/cpuid-" & CpuidVersion &
        ".x86_64.tar.gz",
      sha256 = CpuidLinuxX8664Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "cpuid",
      version = CpuidVersion,
      packageId = "cpuid@" & CpuidVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cpuid@" & CpuidVersion &
        ":linux-x86_64:sha256:" & CpuidLinuxX8664Sha256
