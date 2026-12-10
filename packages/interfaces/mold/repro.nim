## mold -- the fast linker for ELF targets, a drop-in replacement for GNU
## ld (`ld.mold`, or `gcc -fuse-ld=mold`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## build is `packages/source/mold`.
##
## The archive is upstream's own Linux x86_64 build of 2.42.1, the version
## the source recipe builds: `mold-2.42.1-x86_64-linux.tar.gz`, which holds
## `bin/mold`, `lib/mold/mold-wrapper.so` and the man pages under
## `mold-2.42.1-x86_64-linux/`, which `stripComponents = 1` removes. The
## executable links glibc dynamically and needs `libatomic.so.1`. Upstream
## publishes no checksum or signature: the SHA-256 below was computed over
## the downloaded archive. Upstream's builds for other systems are not
## declared here yet.

import repro_project_dsl

const
  MoldVersion = "2.42.1"
  MoldLinuxX86_64Sha256 =
    "6ff270c9bf07d2bec5c98aa324eb7c4daf6a1a4d815c05ff1708049616047855"

package mold:
  provisioning:
    tarball url = "https://github.com/rui314/mold/releases/download/v" &
        MoldVersion & "/mold-" & MoldVersion & "-x86_64-linux.tar.gz",
      sha256 = MoldLinuxX86_64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/mold",
      packageId = "mold@" & MoldVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mold@" & MoldVersion &
        ":linux-x86_64:sha256:" & MoldLinuxX86_64Sha256
