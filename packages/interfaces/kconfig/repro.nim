## kconfig -- KDE Frameworks 6 KConfig (`KF6Config`): typed, persistent
## application settings, and the `kconfig_compiler_kf6` generator its CMake
## macros run.
##
## Realization: nixpkgs' `kdePackages.kconfig` at the pinned nixpkgs (KDE
## Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE builder moves
## the CMake package and the headers to `dev` and keeps the libraries, and
## the tools the CMake targets name, in `out`, so the selector takes both;
## the anchor is the CMake package's config file. See the README, "KDE
## Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/kconfig`
## (`kconfigSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package kconfig:
  provisioning:
    nixPackage "nixpkgs#kdePackages.kconfig^out,dev",
      executablePath = "lib/cmake/KF6Config/KF6ConfigConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
