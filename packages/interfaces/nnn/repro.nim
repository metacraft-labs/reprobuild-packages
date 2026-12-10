## nnn -- n³, the small ncurses terminal file manager.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## realization follows the catalog's shared nixpkgs pin (attribute `nnn`).
## The from-source recipe `packages/source/nnn` builds upstream 5.3.
##
## Upstream also attaches static Linux x86_64 builds to its releases, but
## their executable is named `nnn-static` (and the icon variants
## `nnn-nerd-static`, ...), and an archive arm cannot rename a file inside a
## tar archive, so a `uses: "nnn"` consumer would find no `nnn` on its path.
## No archive arm is declared for that reason.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package nnn:
  provisioning:
    nixPackage "nixpkgs#nnn", executablePath = "bin/nnn",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
