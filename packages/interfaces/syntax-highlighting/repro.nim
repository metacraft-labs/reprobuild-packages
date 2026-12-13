## syntax-highlighting -- KDE Frameworks 6 KSyntaxHighlighting
## (`KF6SyntaxHighlighting`): the syntax highlighting engine and definitions
## Kate and KTextEditor use.
##
## Realization: nixpkgs' `kdePackages.syntax-highlighting` at the pinned
## nixpkgs (KDE Frameworks 6.20.0), outputs `out` and `dev`. nixpkgs' KDE
## builder moves the CMake package and the headers to `dev` and keeps the
## libraries, and the tools the CMake targets name, in `out`, so the
## selector takes both; the anchor is the CMake package's config file. See
## the README, "KDE Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/syntax-highlighting`
## (`syntaxHighlightingSource`, 6.10.0); it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `syntax-highlighting`:
  provisioning:
    nixPackage "nixpkgs#kdePackages.syntax-highlighting^out,dev",
      executablePath = "lib/cmake/KF6SyntaxHighlighting/KF6SyntaxHighlightingConfig.cmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
