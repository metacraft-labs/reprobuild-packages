## umoci -- modifies Open Container Initiative images
## (opencontainers/umoci): unpacks an OCI image layout into a rootfs bundle,
## repacks the changes as a new layer, and edits image configuration, all
## without a daemon or root privileges.
##
## ## Realizations
##
## * Linux x86_64: upstream's release binary for 0.6.0,
##   `umoci.linux.amd64`, a single statically linked executable with no
##   archive around it (`archiveType = "raw"`), renamed to `umoci` on
##   realization. Upstream builds it with `make umoci.static`
##   (`CGO_ENABLED=0`).
## * Any host with Go: `packages/source/umoci` builds the same release from
##   upstream's source tarball.
##
## Upstream also publishes Linux binaries for 386, arm64, ppc64le, riscv64
## and s390x; only x86_64 is pinned here. It publishes no macOS or Windows
## build: umoci manipulates Linux root filesystems.
##
## The SHA-256 below is upstream's: it is the `umoci.linux.amd64` line of
## the `umoci.sha256sum` file attached to the release, which is
## clear-signed by the maintainer key in the repository's `umoci.keyring`
## (EdDSA subkey B64E4955B29FA3D463F2A9062897FAD2B7E9446F; the signature
## verified). The file downloaded from the release matches it (2026-12-10).

import repro_project_dsl

const
  UmociVersion = "0.6.0"
  UmociBase = "https://github.com/opencontainers/umoci/releases/download/v" &
    UmociVersion & "/umoci."

package umoci:
  provisioning:
    tarball url = UmociBase & "linux.amd64",
      sha256 = "b51c267ec394499e42c6fde47f240b7b7dba57ea49df0b5acd304378b82a3b71",
      archiveType = "raw",
      executablePath = "umoci",
      packageId = "umoci@" & UmociVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:umoci@" & UmociVersion &
        ":linux-x86_64:sha256:b51c267ec394499e42c6fde47f240b7b7dba57ea49df0b5acd304378b82a3b71",
      version = UmociVersion
