## dar -- dar (Disk ARchive), the backup and archiving tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
## `packages/source/dar` builds it, its companion programs and libdar64 from
## upstream's release tarball.
##
## Upstream also publishes a statically linked `dar_static` for Linux x86_64
## and aarch64 with each release. Those are the two archive slices below: the
## download is the bare executable (`archiveType = "raw"`), which the realize
## step renames to the declared `executablePath`, `dar`. Upstream publishes
## the companion programs (`dar_manager`, `dar_xform`, `dar_slave`,
## `dar_cp`, `dar_split`) as separate static files beside it; these slices
## realize `dar` alone.
##
## Version 2.8.6, the version the source recipe builds. Each SHA-256 below
## was computed over the downloaded file, whose detached signature
## (`dar_static.sig`) verifies against upstream's signing key (fingerprint
## 1BE4 7606 A74F 178C 7328 43B0 5F64 5B19 16D5 6546); upstream publishes no
## checksum files (2026-12-10).

import repro_project_dsl

const
  DarVersion = "2.8.6"
  DarStaticBase =
    "https://dar.edrusb.org/dar.linux.free.fr/Releases/Dar_static/dar_static_" &
      DarVersion & "_"

package dar:
  provisioning:
    tarball url = DarStaticBase & "x86_64_GNU_Linux/dar_static",
      sha256 = "db8016ea70c4453cf0f99ea6f13d40de893fb4a41252e0472f360740b4927b40",
      archiveType = "raw",
      executablePath = "dar",
      packageId = "dar@" & DarVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dar@" & DarVersion &
        ":linux-x86_64:sha256:db8016ea70c4453cf0f99ea6f13d40de893fb4a41252e0472f360740b4927b40",
      version = DarVersion

    tarball url = DarStaticBase & "aarch64_GNU_Linux/dar_static",
      sha256 = "12593f4503a589ea1c51f9be0a005c705e7bbf7b80552d13d60c11644640a788",
      archiveType = "raw",
      executablePath = "dar",
      packageId = "dar@" & DarVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dar@" & DarVersion &
        ":linux-aarch64:sha256:12593f4503a589ea1c51f9be0a005c705e7bbf7b80552d13d60c11644640a788",
      version = DarVersion
