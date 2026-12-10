## dvtm -- dynamic virtual terminal manager (martanne/dvtm).
##
## Tiles several shells or programs inside one terminal, in the manner of
## the dwm window manager. It does not detach; run it under `abduco` for
## that.
##
## Realizations:
##
## * Nix: nixpkgs' `dvtm` at the catalog's shared pin, the 0.15 release.
## * Source: `packages/source/dvtm` builds the same release against the
##   catalog's `ncurses`.
##
## No release archive is pinned: upstream publishes source tarballs only,
## no Linux binary.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package dvtm:
  provisioning:
    nixPackage "nixpkgs#dvtm", executablePath = "bin/dvtm",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
