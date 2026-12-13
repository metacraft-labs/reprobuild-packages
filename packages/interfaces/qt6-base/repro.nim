## qt6-base -- Qt 6's base module, qtbase: QtCore, QtGui, QtWidgets,
## QtNetwork, QtDBus, QtSql and the rest, the `Qt6` CMake packages, and the
## build tools (`moc`, `rcc`, `uic`, `qmake`).
##
## Realization: nixpkgs' `qt6.qtbase` at the pinned nixpkgs (Qt 6.10.1),
## outputs `out` and `dev`. Unlike the KDE frameworks, nixpkgs keeps Qt's
## CMake packages, libraries and tools in `out`. `dev` holds the mkspecs and,
## in `nix-support/propagated-build-inputs`, the libraries the `Qt6`
## packages find (libglvnd's OpenGL and EGL, libxkbcommon, libgbm, the
## Vulkan headers, Wayland and the X11 libraries); the resolver puts those
## prefixes on the consumer's search paths too. The anchor is the `Qt6`
## package's config file. See the README, "KDE Frameworks 6 and Qt 6 in nix
## mode".
##
## The from-source realization is `packages/source/qt6-base`
## (`qt6BaseSource`, 6.8.1); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `qt6-base`:
  provisioning:
    nixPackage "nixpkgs#qt6.qtbase^out,dev",
      executablePath = "lib/cmake/Qt6/Qt6Config.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
