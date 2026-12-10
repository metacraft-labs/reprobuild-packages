## inotify-tools -- inotifywait and inotifywatch, command-line tools for the
## Linux inotify and fanotify file-change interfaces.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. `inotifywait`
## waits for (or with `--monitor` streams) filesystem events, which is what
## shell scripts that react to file changes run; `inotifywatch` counts them.
## `packages/source/inotify-tools` builds both from source.
##
## ## Realizations
##
## Upstream (https://github.com/inotify-tools/inotify-tools) releases every
## commit on master that passes its CI as `<series>.<commit count>`, and
## publishes static Linux builds with each release:
## `inotify-tools-4.26.291-<cpu>-linux.tar.gz` for `x86_64` and `aarch64`.
## Each holds `usr/bin/inotifywait` and `usr/bin/inotifywatch` (static-pie
## executables), the `fsnotifywait` / `fsnotifywatch` symlinks to them, the
## C-ABI `libinotifytools` (shared and static) under `usr/lib`, its headers
## and the man pages. The aliases select fanotify from the name they are
## run under, which a launcher would not preserve, so only the two tools are
## declared; `inotifywait --fanotify` is the equivalent.
##
## Each SHA-256 below is upstream's own, from the `checksums.txt` published
## with the 4.26.291 release, and matches the archive downloaded from the
## release (2026-12-10). The x86_64 `inotifywait` reported
## `inotifywait 4.26.291` when run after extraction.

import repro_project_dsl

const
  InotifyToolsVersion = "4.26.291"
  InotifyToolsBase =
    "https://github.com/inotify-tools/inotify-tools/releases/download/" &
      InotifyToolsVersion & "/inotify-tools-" & InotifyToolsVersion

package `inotify-tools`:
  executable inotifywait:
    discard

  executable inotifywatch:
    discard

  provisioning:
    tarball url = InotifyToolsBase & "-x86_64-linux.tar.gz",
      sha256 = "21f52b4d617530f5fbea5c20c095f87305d4c2dfe2c1fad33f50a5aa2e66b74f",
      archiveType = "tar.gz",
      executablePath = "usr/bin/inotifywait",
      extraExecutable = "usr/bin/inotifywatch",
      packageId = "inotify-tools@" & InotifyToolsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:inotify-tools@" & InotifyToolsVersion &
        ":linux-x86_64:sha256:21f52b4d617530f5fbea5c20c095f87305d4c2dfe2c1fad33f50a5aa2e66b74f",
      version = InotifyToolsVersion

    tarball url = InotifyToolsBase & "-aarch64-linux.tar.gz",
      sha256 = "a8478be3539fca2f132a0c68cea17f2948b21185c88b41a7cceb1b8ebb8d4ccc",
      archiveType = "tar.gz",
      executablePath = "usr/bin/inotifywait",
      extraExecutable = "usr/bin/inotifywatch",
      packageId = "inotify-tools@" & InotifyToolsVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:inotify-tools@" & InotifyToolsVersion &
        ":linux-aarch64:sha256:a8478be3539fca2f132a0c68cea17f2948b21185c88b41a7cceb1b8ebb8d4ccc",
      version = InotifyToolsVersion
