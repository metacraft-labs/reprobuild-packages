## ksolid -- KDE Frameworks 6 Solid (`KF6Solid`): hardware discovery and
## control (storage devices, power and network state) through UDisks2,
## UPower and udev.
##
## Realization: nixpkgs' `kdePackages.solid` at the pinned nixpkgs (KDE
## Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE builder moves
## the CMake package and the headers to `dev` and keeps the libraries, and
## the tools the CMake targets name, in `out`, so the selector takes both;
## the anchor is the CMake package's config file. See the README, "KDE
## Frameworks 6 and Qt 6 in nix mode".
##
## The catalog names it `ksolid`; upstream and nixpkgs call it `solid`, and
## the realization is reported under that name.
##
## The from-source realization is `packages/source/ksolid` (`ksolidSource`,
## 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ksolid:
  provisioning:
    nixPackage "nixpkgs#kdePackages.solid^out,dev",
      executablePath = "lib/cmake/KF6Solid/KF6SolidConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
