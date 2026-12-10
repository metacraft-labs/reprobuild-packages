## scdoc -- the man-page generator that renders scdoc markup (`*.scd`)
## into roff.
##
## sway, wlroots-based tools, libseat, kanshi, mako and other Wayland
## projects write their manuals in scdoc and call `scdoc` at build time
## (Meson's `find_program('scdoc')` or a Makefile `$(SCDOC)` rule), so
## the package is a build tool of those recipes.
##
## Realization: nixpkgs' `scdoc`, at the pinned nixpkgs, anchored on the
## executable, and the from-source recipe under `packages/source/scdoc`.
## No release archive is pinned: upstream publishes source tags only, no
## Linux binaries.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package scdoc:
  provisioning:
    nixPackage "nixpkgs#scdoc", executablePath = "bin/scdoc",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
