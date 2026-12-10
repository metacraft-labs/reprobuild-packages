## fend -- an arbitrary-precision, unit-aware calculator (printfn/fend):
## `fend '3 ft to m'`, `fend '5 kg in lb'`, `fend 'sqrt(2)'`. One-shot
## expressions are its arguments; with none it starts an interactive prompt.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/fend` builds the same version from the crate.
##
## ## Realizations
##
## Upstream's release zip for Linux x86_64
## (https://github.com/printfn/fend/releases/tag/v1.5.9). Upstream builds
## each Linux target twice, against glibc and against musl; the musl build is
## pinned because it is a static executable and so asks nothing of the host's
## C library. The zip holds the one file `fend` at its root, so there is
## nothing to strip.
##
## The release binary is built with upstream's default features, which
## include fetching currency exchange rates over the network when an
## expression names a currency. The source recipe builds without that
## feature; both realizations publish the same command at the same version.
##
## The SHA-256 below was computed over the zip downloaded from the GitHub
## release (2026-12-10). Upstream publishes no checksum file beside its
## release assets, so there is no upstream digest to compare it with.

import repro_project_dsl

const
  FendVersion = "1.5.9"
  FendLinuxX86_64Sha256 =
    "af6574d8e89ed78b0b1eaaa5e21fea1feb799f2d93029734cb18f49ee671b408"

package fend:
  provisioning:
    tarball url = "https://github.com/printfn/fend/releases/download/v" &
        FendVersion & "/fend-" & FendVersion & "-linux-x86_64-musl.zip",
      sha256 = FendLinuxX86_64Sha256,
      archiveType = "zip",
      executablePath = "fend",
      packageId = "fend@" & FendVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fend@" & FendVersion &
        ":linux-x86_64:sha256:" & FendLinuxX86_64Sha256,
      version = FendVersion
