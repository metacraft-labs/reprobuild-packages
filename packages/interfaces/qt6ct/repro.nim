## qt6ct -- the Qt 6 Configuration Tool: a Qt platform theme plugin and a
## settings application that let Qt 6 applications follow a chosen style,
## icon theme, palette and fonts outside KDE Plasma (for example under Sway,
## with `QT_QPA_PLATFORMTHEME=qt6ct`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/qt6ct`. Upstream publishes
## source tarballs only, so no release archive is pinned. The Nix
## contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `qt6Packages.qt6ct` to this name.

import repro_project_dsl

package `qt6ct`:
  discard
