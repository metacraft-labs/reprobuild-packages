## kmon -- kmon, the Linux kernel manager and activity monitor: a terminal
## UI that lists the loaded kernel modules, loads, unloads and blacklists
## them, shows their `modinfo`, and follows the kernel ring buffer
## (orhun/kmon).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Linux only:
## it reads `/proc/modules` and runs `modprobe`, `modinfo` and `dmesg` from
## the host's PATH.
##
## Version 1.7.1, the newest release, which `packages/source/kmon` also
## builds from source -- an alternative realization of one package, not a
## second package.
##
## * Linux x86_64: upstream's static `x86_64-unknown-linux-musl` build
##   rather than the glibc one, so the binary runs whatever the host's libc
##   (the glibc build needs glibc 2.34). The tar.gz holds `kmon` under a
##   `kmon-1.7.1/` directory, beside its man page and shell completions;
##   `stripComponents = 1` removes the directory.
##
## Only the Linux x86_64 archive is pinned here.
##
## Upstream publishes a SHA-512 file beside the archive
## (`kmon-1.7.1-x86_64-unknown-linux-musl.tar.gz.sha512`). The SHA-256 below
## was computed over the downloaded archive, whose SHA-512 matched
## upstream's file (2026-12-10). The archive's executable was not run.

import repro_project_dsl

const
  KmonVersion = "1.7.1"
  KmonBase = "https://github.com/orhun/kmon/releases/download/v" &
    KmonVersion & "/kmon-" & KmonVersion & "-"

package kmon:
  provisioning:
    tarball url = KmonBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "2d8ba69d000f5f5a01ba9cb6d135aec5b323478f0dcb7f670766314ad306d565",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "kmon",
      packageId = "kmon@" & KmonVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kmon@" & KmonVersion &
        ":linux-x86_64:sha256:2d8ba69d000f5f5a01ba9cb6d135aec5b323478f0dcb7f670766314ad306d565",
      version = KmonVersion
