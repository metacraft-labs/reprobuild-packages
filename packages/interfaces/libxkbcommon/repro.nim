## libxkbcommon -- the XKB keymap compiler and keyboard state library
## (`libxkbcommon`, and `libxkbcommon-x11` for X11 clients), which Qt's
## platform plugins and Wayland compositors translate key events with.
##
## Realization: nixpkgs' `libxkbcommon` at the pinned nixpkgs (1.11.0),
## outputs `out` (the libraries) and `dev` (the headers and pkg-config
## files). The anchor is the main header, in `dev`.
##
## The engine adds `libxkbcommon >=1.5` to the `buildDeps:` of every recipe
## that declares a `qt6-*` dependency, so a nix-mode build of any Qt
## consumer resolves this interface. See the README, "KDE Frameworks 6 and
## Qt 6 in nix mode".
##
## The from-source realization is `packages/source/libxkbcommon`
## (`libxkbcommonSource`, 1.13.2); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package libxkbcommon:
  provisioning:
    nixPackage "nixpkgs#libxkbcommon^out,dev",
      executablePath = "include/xkbcommon/xkbcommon.h",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
