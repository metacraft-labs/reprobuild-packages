## unbound -- NLnet Labs' validating, recursive and caching DNS resolver
## (NLnetLabs/unbound).
##
## The daemon, `unbound-checkconf`, `unbound-control`, `unbound-anchor`,
## `unbound-host` and `libunbound`. The canonical identity of the package;
## `packages/source/unbound` builds it from source.
##
## Realization: nixpkgs' `unbound` at the pinned nixpkgs (1.24.1 there),
## which installs the daemon under `bin`, the anchor. No release archive is
## pinned: upstream publishes source tarballs only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package unbound:
  provisioning:
    nixPackage "nixpkgs#unbound", executablePath = "bin/unbound",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
