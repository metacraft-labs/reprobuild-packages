## ccache -- the compiler cache: it wraps a C/C++ compiler and serves a
## previous result when the same compilation comes round again.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## build is `packages/source/ccache`.
##
## The archive is upstream's own Linux x86_64 build of 4.14.4, the version
## the source recipe builds: `ccache-4.14.4-linux-x86_64-musl-static.tar.xz`,
## a statically linked executable under `ccache-4.14.4-linux-x86_64-musl-
## static/`, which `stripComponents = 1` removes. The static build is used
## rather than the glibc one so the archive runs on any Linux. Upstream signs
## its release assets with minisign and publishes no checksum file: the
## SHA-256 below was computed over the downloaded archive after its
## signature verified against the key upstream publishes on ccache.dev.
## Upstream's builds for other systems are not declared here yet.

import repro_project_dsl

const
  CcacheVersion = "4.14.4"
  CcacheLinuxX86_64Sha256 =
    "fd8e69ccb112308b60e4d2af96dab4f862f92118d115a10510bd6bfd8f52285b"

package ccache:
  provisioning:
    tarball url = "https://github.com/ccache/ccache/releases/download/v" &
        CcacheVersion & "/ccache-" & CcacheVersion &
        "-linux-x86_64-musl-static.tar.xz",
      sha256 = CcacheLinuxX86_64Sha256,
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "ccache",
      packageId = "ccache@" & CcacheVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ccache@" & CcacheVersion &
        ":linux-x86_64:sha256:" & CcacheLinuxX86_64Sha256
