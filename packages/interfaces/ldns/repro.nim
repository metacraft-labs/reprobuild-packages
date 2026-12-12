## ldns -- NLnet Labs' DNS library and its `drill` lookup tool
## (NLnetLabs/ldns).
##
## `drill` is the `dig`-style query and DNSSEC chase tool; the library is
## what DNSSEC tooling links. The canonical identity of the package;
## `packages/source/ldns` builds both from source.
##
## Realization: nixpkgs' `ldns` at the pinned nixpkgs (1.8.4 there). The
## anchor is `bin/drill`, which nixpkgs keeps in the `out` output. No
## release archive is pinned: upstream publishes source tarballs only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ldns:
  provisioning:
    nixPackage "nixpkgs#ldns", executablePath = "bin/drill",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
