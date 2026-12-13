## extra-cmake-modules -- ECM, KDE's extra CMake modules (`ECM`): the CMake
## package every KDE Frameworks project finds first, with
## `find_package(ECM ... NO_MODULE)`, for `KDEInstallDirs`,
## `KDECMakeSettings`, `ECMGenerateExportHeader` and the rest. It ships no
## compiled code.
##
## Realization: nixpkgs' `kdePackages.extra-cmake-modules` at the pinned
## nixpkgs (6.20.0). Its one output besides `debug`, `out`, holds the modules
## under `share/ECM`; the anchor is the package's config file there. See the
## README, "KDE Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/extra-cmake-modules`
## (`extraCmakeModulesSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `extra-cmake-modules`:
  provisioning:
    nixPackage "nixpkgs#kdePackages.extra-cmake-modules",
      executablePath = "share/ECM/cmake/ECMConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
