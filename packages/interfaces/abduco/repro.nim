## abduco -- session management for terminal programs (martanne/abduco).
##
## Runs a program in a session that survives the terminal it was started
## from: detach with Ctrl-\, re-attach later with `abduco -a <name>`. It
## provides the detach part of `screen`/`tmux` and nothing else, and pairs
## with `dvtm` for window management.
##
## Realizations:
##
## * Nix: nixpkgs' `abduco` at the catalog's shared pin, which builds a
##   2020 snapshot of upstream's master (`0.6.0-unstable-2020-04-30`).
## * Source: `packages/source/abduco` builds the 0.6 release.
##
## No release archive is pinned: upstream publishes source tarballs only,
## no Linux binary.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package abduco:
  provisioning:
    nixPackage "nixpkgs#abduco", executablePath = "bin/abduco",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
