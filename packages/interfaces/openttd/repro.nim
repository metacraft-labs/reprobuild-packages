## openttd -- OpenTTD, the open-source transport simulation game based on
## Transport Tycoon Deluxe (OpenTTD/OpenTTD).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/openttd`.
##
## The release archive is upstream's own Linux x86_64 build of 15.3,
## `openttd-15.3-linux-generic-amd64.tar.xz` from cdn.openttd.org. Its
## SHA-256 is the one upstream publishes beside it (`.sha256sum` and the
## release's `manifest.yaml`), and the bytes downloaded on 2026-12-10 matched.
## The archive holds one directory, `openttd-15.3-linux-generic-amd64/`,
## which `stripComponents = 1` removes. It is a flat tree, not an FHS one:
## the `openttd` binary (glibc 2.28 or later and the system libstdc++; SDL2,
## ICU, FreeType and curl linked in statically), with `lang/`, `baseset/`,
## `ai/`, `game/` and `scripts/` beside it, and FluidSynth and its libraries
## in `lib/` (RUNPATH `$ORIGIN/lib`). The binary finds that data next to
## itself only when it is started by a path that names its directory. Started
## by bare name through a symlink on `PATH`, it looks only in the per-user and
## system data directories. Upstream publishes no Linux aarch64 build.

import repro_project_dsl

const
  OpenttdVersion = "15.3"
  OpenttdLinuxArchiveHash =
    "f49eb25d61b00f8f4d332fee02b530ad75552d1efb8f2bb01e7ca5e6540fe059"

package openttd:
  versions:
    "15.3":
      sourceRepository = "https://github.com/OpenTTD/OpenTTD"

  provisioning:
    tarball url = "https://cdn.openttd.org/openttd-releases/" & OpenttdVersion &
        "/openttd-" & OpenttdVersion & "-linux-generic-amd64.tar.xz",
      sha256 = OpenttdLinuxArchiveHash,
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "openttd",
      packageId = "openttd@" & OpenttdVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:openttd@" & OpenttdVersion &
        ":linux-x86_64:sha256:" & OpenttdLinuxArchiveHash

  executable openttd:
    ## The game, and with `-D` its dedicated server.
    discard
