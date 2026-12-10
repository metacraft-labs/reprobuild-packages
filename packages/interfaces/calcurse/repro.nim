## calcurse -- calcurse, the terminal calendar and to-do list.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `calcurse` attribute, and the source
## recipe `packages/source/calcurse` (`calcurseSource`), which builds 4.9.1
## from upstream's release tarball. Upstream publishes no prebuilt Linux
## binaries, so there is no archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package calcurse:
  provisioning:
    nixPackage "nixpkgs#calcurse", executablePath = "bin/calcurse",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
