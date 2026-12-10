## tmuxp -- the tmux session manager (tmux-python/tmuxp).
##
## Loads, freezes and edits tmux workspaces described in YAML or JSON; it
## needs `tmux` (3.3a or newer) and `python3` on PATH at run time.
##
## Realizations:
##
## * Nix: nixpkgs' `tmuxp` application at the catalog's shared pin, which
##   resolves an older release (1.56.0); it differs from the source build by
##   release only, not by the command it provides.
## * Source: `packages/source/tmuxp` assembles 1.84.0 with the catalog's
##   `python-libtmux` and `python-pyyaml`.
##
## No release archive is pinned: upstream publishes only the PyPI sdist and
## a pure-Python wheel, no Linux binary.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package tmuxp:
  provisioning:
    nixPackage "nixpkgs#tmuxp", executablePath = "bin/tmuxp",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
