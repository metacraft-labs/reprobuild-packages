## rink -- a unit-aware calculator and unit converter (tiffany352/rink-rs):
## `rink '3 ft -> m'`, `rink 'c * 1 year -> lightyear'`. One-shot queries
## are its arguments; with none it starts an interactive prompt.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/rink` builds the same version from the crate.
##
## ## Realizations
##
## Upstream's release zip for Linux x86_64, `Rink.CLI.Linux.zip`
## (https://github.com/tiffany352/rink-rs/releases/tag/v0.9.0). It holds the
## one file `rink` at its root, so there is nothing to strip. That
## executable is dynamically linked against OpenSSL 3 (`libssl.so.3`,
## `libcrypto.so.3`), zlib (`libz.so.1`), `libgcc_s` and glibc 2.39 or
## newer, all of which it expects the host to provide. The source recipe's
## executable links only OpenSSL and the C runtime dynamically.
##
## Upstream development has moved to Codeberg
## (https://codeberg.org/tiffany352/rink); the GitHub release is the one
## pinned here, as the other release archive interfaces in this catalog pin
## theirs.
##
## The SHA-256 below was computed over the zip downloaded from the GitHub
## release (2026-12-10). Upstream publishes no checksum file beside its
## release assets, so there is no upstream digest to compare it with.

import repro_project_dsl

const
  RinkVersion = "0.9.0"
  RinkLinuxX86_64Sha256 =
    "35a96740039ba1cbb56bcd341b7502eb6b5bf4ee93158cca230fe54955a84105"

package rink:
  provisioning:
    tarball url = "https://github.com/tiffany352/rink-rs/releases/download/v" &
        RinkVersion & "/Rink.CLI.Linux.zip",
      sha256 = RinkLinuxX86_64Sha256,
      archiveType = "zip",
      executablePath = "rink",
      packageId = "rink@" & RinkVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rink@" & RinkVersion &
        ":linux-x86_64:sha256:" & RinkLinuxX86_64Sha256,
      version = RinkVersion
