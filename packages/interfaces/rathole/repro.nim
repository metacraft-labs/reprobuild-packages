## rathole -- a reverse proxy for NAT traversal
## (https://github.com/rathole-org/rathole). One `rathole` command runs both
## the server on the public host and the client next to the service.
##
## ## Realizations
##
## Upstream's release archive for 0.5.0
## (https://github.com/rathole-org/rathole/releases/tag/v0.5.0) for Linux
## x86_64, `rathole-x86_64-unknown-linux-gnu.zip`. It holds one member,
## `rathole`, at the archive root. 0.5.0 is upstream's newest release
## (2023-10-01).
##
## This binary is not self-contained. It links glibc (2.34 or newer) and
## OpenSSL 3 (`libssl.so.3`, `libcrypto.so.3`) dynamically, because the
## release is built with the `native-tls` backend, and it is packed with
## UPX. It runs only on a host that provides both libraries.
##
## Upstream publishes no checksum file for this release. The SHA-256 below
## was computed over the archive downloaded from the GitHub release
## (2026-12-10), the same bytes under the repository's old name,
## `rapiz1/rathole`.
##
## Only the Linux x86_64 archive is pinned. Upstream also publishes macOS,
## Windows and other Linux CPU archives for this release.
##
## There is no Nix arm. The nixpkgs attribute is `rathole`, a snapshot of
## the main branch (0.5.0-unstable-2024-06-06 at the catalog's pinned
## nixpkgs revision), so a Nix arm would realize other code under this
## version.
##
## `packages/source/rathole` builds a newer snapshot of the main branch
## with the `rustls` backend. Its Cargo.toml still says 0.5.0, and its
## header says why it does not build the tag.

import repro_project_dsl

const
  RatholeVersion = "0.5.0"
  RatholeBase = "https://github.com/rathole-org/rathole/releases/download/v" &
    RatholeVersion & "/rathole-"

package rathole:
  provisioning:
    tarball url = RatholeBase & "x86_64-unknown-linux-gnu.zip",
      sha256 = "3e7d0d0f365120cd3cd351d147d1a12ee960c8068b464d4dd533a3821873b80e",
      archiveType = "zip",
      executablePath = "rathole",
      packageId = "rathole@" & RatholeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rathole@" & RatholeVersion &
        ":linux-x86_64:sha256:3e7d0d0f365120cd3cd351d147d1a12ee960c8068b464d4dd533a3821873b80e",
      version = RatholeVersion
