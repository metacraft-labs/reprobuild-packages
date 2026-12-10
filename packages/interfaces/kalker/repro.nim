## kalker -- a scientific calculator with math syntax, user-defined
## variables and functions, derivatives, integrals and complex numbers
## (PaddiM8/kalker): `kalker '2sqrt(16) + 3'`, `kalker 'f(x) = x^2'`. One
## expression is its argument; with none it starts an interactive prompt.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/kalker` builds the same version from the crate,
## linked against the catalog's GMP, MPFR and MPC.
##
## ## Realizations
##
## Upstream's release executable for Linux x86_64
## (https://github.com/PaddiM8/kalker/releases/tag/v2.2.3): a bare file,
## `kalker-linux`, with no archive around it, so the slice is
## `archiveType = "raw"` and the realize step names it `kalker`. It is
## linked against glibc (2.34 or newer) and `libgcc_s`, with GMP and MPFR
## compiled in.
##
## The SHA-256 below was computed over the file downloaded from the GitHub
## release (2026-12-10). Upstream publishes no checksum file beside its
## release assets, so there is no upstream digest to compare it with.

import repro_project_dsl

const
  KalkerVersion = "2.2.3"
  KalkerLinuxX86_64Sha256 =
    "5a8b6b9eb7f3f507675680846035bfb59f864e92f869f2db07467d3bf16c0bb3"

package kalker:
  provisioning:
    tarball url = "https://github.com/PaddiM8/kalker/releases/download/v" &
        KalkerVersion & "/kalker-linux",
      sha256 = KalkerLinuxX86_64Sha256,
      archiveType = "raw",
      executablePath = "kalker",
      packageId = "kalker@" & KalkerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kalker@" & KalkerVersion &
        ":linux-x86_64:sha256:" & KalkerLinuxX86_64Sha256,
      version = KalkerVersion
