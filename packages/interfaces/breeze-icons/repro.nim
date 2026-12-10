## breeze-icons -- KDE's Breeze and Breeze Dark icon themes, part of KDE
## Frameworks, plus the `KF6BreezeIcons` library that embeds them as a Qt
## resource. KDE applications show missing icons without it.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/breeze-icons`. KDE publishes
## source tarballs only, so no release archive is pinned. The Nix
## contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `kdePackages.breeze-icons` to this name.

import repro_project_dsl

package `breeze-icons`:
  discard
