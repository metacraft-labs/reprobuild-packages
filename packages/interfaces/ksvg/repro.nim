## ksvg -- KDE Frameworks 6 KSvg (`KF6Svg`): themed, cached SVG rendering
## for QtQuick and QtWidgets components.
##
## Realization: nixpkgs' `kdePackages.ksvg` at the pinned nixpkgs (KDE
## Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE builder moves
## the CMake package and the headers to `dev` and keeps the libraries, and
## the tools the CMake targets name, in `out`, so the selector takes both;
## the anchor is the CMake package's config file. See the README, "KDE
## Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/ksvg` (`ksvgSource`,
## 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ksvg:
  provisioning:
    nixPackage "nixpkgs#kdePackages.ksvg^out,dev",
      executablePath = "lib/cmake/KF6Svg/KF6SvgConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
