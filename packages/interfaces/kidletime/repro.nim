## kidletime -- KDE Frameworks 6 KIdleTime (`KF6IdleTime`): user idle-time
## reporting, with its X11 and Wayland backends as plugins.
##
## Realization: nixpkgs' `kdePackages.kidletime` at the pinned nixpkgs (KDE
## Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE builder moves
## the CMake package and the headers to `dev` and keeps the libraries, and
## the tools the CMake targets name, in `out`, so the selector takes both;
## the anchor is the CMake package's config file. See the README, "KDE
## Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/kidletime`
## (`kidletimeSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package kidletime:
  provisioning:
    nixPackage "nixpkgs#kdePackages.kidletime^out,dev",
      executablePath = "lib/cmake/KF6IdleTime/KF6IdleTimeConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
