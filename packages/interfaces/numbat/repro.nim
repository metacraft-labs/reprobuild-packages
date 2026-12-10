## numbat -- a statically typed programming language and calculator for
## scientific computations with physical units (sharkdp/numbat):
## `numbat -e '3 ft -> m'`, `numbat -e 'c * 1 year -> lightyears'`. With
## no expression it starts an interactive prompt.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The crate is
## `numbat-cli` and the command is `numbat`; the source recipe
## `packages/source/numbat` builds the same version from that crate.
##
## ## Realizations
##
## Upstream's release archive for Linux x86_64
## (https://github.com/sharkdp/numbat/releases/tag/v1.24.0). Upstream builds
## each Linux target against glibc and against musl; the musl build is
## pinned because it is a static executable and so asks nothing of the
## host's C library. The archive holds everything under
## `numbat-v1.24.0-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes: the `numbat` executable, the licences, a README, icons with a
## desktop entry, and a copy of the standard library's `modules/`. The
## executable embeds those modules, so the copy is not needed to run it.
##
## The SHA-256 below was computed over the archive downloaded from the GitHub
## release (2026-12-10). Upstream publishes no checksum file beside its
## release assets, so there is no upstream digest to compare it with.

import repro_project_dsl

const
  NumbatVersion = "1.24.0"
  NumbatLinuxX86_64Sha256 =
    "2025bc4196774336b774c1f7a9c6f45a003b9b2cbac62e577809ddd3a431c9ca"

package numbat:
  provisioning:
    tarball url = "https://github.com/sharkdp/numbat/releases/download/v" &
        NumbatVersion & "/numbat-v" & NumbatVersion &
        "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = NumbatLinuxX86_64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "numbat",
      packageId = "numbat@" & NumbatVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:numbat@" & NumbatVersion &
        ":linux-x86_64:sha256:" & NumbatLinuxX86_64Sha256,
      version = NumbatVersion
