## kirigami -- KDE Frameworks 6 Kirigami (`KF6Kirigami`): the QtQuick
## component set for convergent applications.
##
## Realization: nixpkgs' `kdePackages.kirigami.unwrapped` at the pinned
## nixpkgs (KDE Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE
## builder moves the CMake package and the headers to `dev` and keeps the
## libraries, and the tools the CMake targets name, in `out`, so the
## selector takes both; the anchor is the CMake package's config file. See
## the README, "KDE Frameworks 6 and Qt 6 in nix mode".
##
## nixpkgs' `kdePackages.kirigami` is a wrapper with no files of its own: it
## propagates this unwrapped build and qqc2-desktop-style, the QtQuick
## Controls style Kirigami loads at run time, so its `out` holds no CMake
## package for the anchor to find. The selector names the unwrapped build;
## the style is a run-time dependency, not something a consumer builds
## against.
##
## The from-source realization is `packages/source/kirigami`
## (`kirigamiSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package kirigami:
  provisioning:
    nixPackage "nixpkgs#kdePackages.kirigami.unwrapped^out,dev",
      executablePath = "lib/cmake/KF6Kirigami/KF6KirigamiConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
