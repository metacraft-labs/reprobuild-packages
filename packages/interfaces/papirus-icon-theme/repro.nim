## papirus-icon-theme -- the Papirus icon themes (Papirus, Papirus-Dark,
## Papirus-Light, ePapirus, ePapirus-Dark), which cover many applications
## the hicolor and Adwaita themes lack.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/papirus-icon-theme`.
## Upstream publishes source tags only, so no release archive is pinned. The
## Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `papirus-icon-theme` to this name.

import repro_project_dsl

package `papirus-icon-theme`:
  discard
