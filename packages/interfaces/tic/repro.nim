## tic -- the ncurses terminfo compiler.
##
## Compiles terminfo source descriptions into the binary entries under a
## terminfo directory (`$TERMINFO`, or `share/terminfo`). Programs that
## ship their own terminal description run it at install time; `dvtm`'s
## `make install` is one.
##
## Its own identity, beside the `ncurses` library, for the reason `strip`
## and `ar` stand beside `binutils`: a recipe names the program it runs,
## and the `ncurses` selection anchors on the library and is never looked
## up on PATH.
##
## Realizations:
##
## * Nix: the `tic` program of nixpkgs' `ncurses` at the catalog's shared
##   pin, which ships it in the package's default output.
## * Source: `packages/source/ncurses` builds `tic` with the library.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package tic:
  provisioning:
    nixPackage "nixpkgs#ncurses", executablePath = "bin/tic",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
