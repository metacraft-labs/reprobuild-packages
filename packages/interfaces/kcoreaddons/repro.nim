## kcoreaddons -- KDE Frameworks 6 KCoreAddons (`KF6CoreAddons`): the
## non-GUI additions to QtCore the other frameworks build on: jobs, plugin
## metadata, process and file utilities.
##
## Realization: nixpkgs' `kdePackages.kcoreaddons` at the pinned nixpkgs
## (KDE Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE builder
## moves the CMake package and the headers to `dev` and keeps the libraries,
## and the tools the CMake targets name, in `out`, so the selector takes
## both; the anchor is the CMake package's config file. See the README, "KDE
## Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/kcoreaddons`
## (`kcoreaddonsSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package kcoreaddons:
  provisioning:
    nixPackage "nixpkgs#kdePackages.kcoreaddons^out,dev",
      executablePath = "lib/cmake/KF6CoreAddons/KF6CoreAddonsConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
