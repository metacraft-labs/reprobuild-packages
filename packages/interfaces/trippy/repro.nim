## trippy — traceroute and ping in one terminal UI (fujiapple852/trippy).
##
## The canonical identity of the package; the command it provides is `trip`.
## Its source realization is `packages/source/trippy`, which builds the same
## release.
##
## The Linux x86_64 archive is upstream's static musl build of 0.13.0,
## `trippy-0.13.0-x86_64-unknown-linux-musl.tar.gz`, which wraps `trip` in one
## directory of the same name. Upstream publishes no checksum file; the
## SHA-256 below was computed over the asset downloaded on 2026-12-10.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which also
## carries 0.13.0.
##
## On Linux `trip` needs `CAP_NET_RAW` (or root) to open its raw sockets;
## the operating system grants that, not this package.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TrippyVersion = "0.13.0"
  TrippyLinuxX64 = "trippy-" & TrippyVersion & "-x86_64-unknown-linux-musl"

package trippy:
  provisioning:
    nixPackage "nixpkgs#trippy", executablePath = "bin/trip",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/fujiapple852/trippy/releases/download/" &
        TrippyVersion & "/" & TrippyLinuxX64 & ".tar.gz",
      sha256 = "aa2b7b2a0773f3cc04da691100419049950b690fe3736d25e24ac955b63d6056",
      archiveType = "tar.gz",
      executablePath = TrippyLinuxX64 & "/trip",
      packageId = "trippy@" & TrippyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:trippy@" & TrippyVersion &
        ":linux-x86_64:sha256:aa2b7b2a0773f3cc04da691100419049950b690fe3736d25e24ac955b63d6056"
