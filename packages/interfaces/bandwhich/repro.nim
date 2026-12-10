## bandwhich — bandwidth use by process, connection and host (imsnif/bandwhich).
##
## The canonical identity of the package. Its source realization is
## `packages/source/bandwhich`, which builds the same release.
##
## The Linux x86_64 archive is upstream's static musl build of 0.23.1,
## `bandwhich-v0.23.1-x86_64-unknown-linux-musl.tar.gz`: `bandwhich` at its
## root beside an `assets/` directory with the man page and shell
## completions. Upstream publishes no checksum file; the SHA-256 below was
## computed over the asset downloaded on 2026-12-10.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which also
## carries 0.23.1.
##
## On Linux bandwhich needs `CAP_NET_RAW`, `CAP_NET_ADMIN`, `CAP_SYS_PTRACE`
## and `CAP_DAC_READ_SEARCH` (or root); the operating system grants those,
## not this package.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  BandwhichVersion = "0.23.1"
  BandwhichBase = "https://github.com/imsnif/bandwhich/releases/download/v" &
    BandwhichVersion & "/bandwhich-v" & BandwhichVersion & "-"

package bandwhich:
  provisioning:
    nixPackage "nixpkgs#bandwhich", executablePath = "bin/bandwhich",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = BandwhichBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "fec93e01c393cd3ef8aa168a675dffb8fa4841d5fd93390b5d14f238ae29e59c",
      archiveType = "tar.gz",
      executablePath = "bandwhich",
      packageId = "bandwhich@" & BandwhichVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:bandwhich@" & BandwhichVersion &
        ":linux-x86_64:sha256:fec93e01c393cd3ef8aa168a675dffb8fa4841d5fd93390b5d14f238ae29e59c"
