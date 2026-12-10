## trash-cli -- the command-line interface to the freedesktop.org trash can
## (`trash-put`, `trash-list`, `trash-restore`, `trash-empty`, `trash-rm`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## realization follows the catalog's shared nixpkgs pin (attribute
## `trash-cli`). The from-source recipe `packages/source/trash-cli` builds
## the same release. Upstream publishes no binaries: trash-cli is pure
## Python.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `trash-cli`:
  provisioning:
    nixPackage "nixpkgs#trash-cli", executablePath = "bin/trash-put",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
