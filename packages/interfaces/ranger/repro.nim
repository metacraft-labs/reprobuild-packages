## ranger -- the console file manager with VI key bindings, and its `rifle`
## file opener.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## realization follows the catalog's shared nixpkgs pin (attribute `ranger`).
## The from-source recipe `packages/source/ranger` builds the 1.9.4 release.
## Upstream publishes no binaries: ranger is pure Python.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ranger:
  provisioning:
    nixPackage "nixpkgs#ranger", executablePath = "bin/ranger",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
