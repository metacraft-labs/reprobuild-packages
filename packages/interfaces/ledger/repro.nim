## ledger -- Ledger, the double-entry plain-text accounting tool. Not to be
## confused with `ledger-wallet`, the hardware-wallet application.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `ledger` attribute, and the source
## recipe `packages/source/ledger` (`ledgerSource`), which builds 3.4.1 from
## upstream's release tag. Upstream publishes no prebuilt Linux binaries, so
## there is no archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ledger:
  provisioning:
    nixPackage "nixpkgs#ledger", executablePath = "bin/ledger",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
