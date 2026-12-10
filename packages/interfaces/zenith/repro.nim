## zenith -- zenith, a terminal system monitor in the manner of `top` and
## `htop` that adds zoomable charts of CPU, memory, network and disk use and
## per-process disk I/O (bvaisvil/zenith).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 0.15.1, the newest release.
##
## * Linux x86_64: upstream's static `Linux-musl-x86_64` build rather than
##   the glibc one, so the binary runs whatever the host's libc. It is built
##   without the optional `nvidia` feature (GPU statistics through NVML).
##   The tar.gz holds the `zenith` executable and a README at its root, so
##   nothing is stripped.
##
## Only the Linux x86_64 archive is pinned here.
##
## The SHA-256 below is the one upstream publishes beside the archive
## (`zenith-Linux-musl-x86_64.tar.gz.sha256`); the downloaded archive
## hashed to the same value (2026-12-10). The archive's executable was not
## run.

import repro_project_dsl

const
  ZenithVersion = "0.15.1"
  ZenithBase = "https://github.com/bvaisvil/zenith/releases/download/" &
    ZenithVersion & "/zenith-"

package zenith:
  provisioning:
    tarball url = ZenithBase & "Linux-musl-x86_64.tar.gz",
      sha256 = "bf3a3235066442ae74909c3867ee1f0a3ede065623fef0520f6924201af743c9",
      archiveType = "tar.gz",
      executablePath = "zenith",
      packageId = "zenith@" & ZenithVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:zenith@" & ZenithVersion &
        ":linux-x86_64:sha256:bf3a3235066442ae74909c3867ee1f0a3ede065623fef0520f6924201af743c9",
      version = ZenithVersion
