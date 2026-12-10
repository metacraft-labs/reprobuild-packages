## kvantum -- Kvantum, an SVG-based theme engine for Qt applications: a Qt
## style plugin, its themes, and the `kvantummanager` and `kvantumpreview`
## applications. With qt6ct it lets Qt applications follow the desktop theme
## outside KDE Plasma.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/kvantum`. Upstream publishes
## source tarballs only, so no release archive is pinned. The Nix
## contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `qt6Packages.qtstyleplugin-kvantum` to this name.

import repro_project_dsl

package `kvantum`:
  discard
