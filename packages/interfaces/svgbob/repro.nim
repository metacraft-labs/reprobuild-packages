## svgbob -- turns ASCII-art diagrams into SVG (ivanceras/svgbob).
##
## The canonical identity of the package. Its command is `svgbob`: upstream
## renamed the binary its CLI crate builds to `svgbob_cli` in 0.6.3, and the
## distributions put the old name back -- nixpkgs renames the binary to
## `svgbob`, Homebrew links `svgbob` to `svgbob_cli`. The program names
## itself `svgbob` either way (`--version` prints `svgbob <version>`).
##
## Realizations:
##
## * Nix: nixpkgs' `svgbob` attribute (the `svgbob_cli` crate, binary renamed
##   to `svgbob`), at the pinned nixpkgs, which carries 0.7.6.
## * Source: `packages/source/svgbob`, which builds the same 0.7.6 and
##   publishes both names.
##
## No release archive is pinned: upstream publishes no binaries (its release
## workflow only keeps CI artifacts), for Linux x86_64 or any other platform.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package svgbob:
  provisioning:
    nixPackage "nixpkgs#svgbob", executablePath = "bin/svgbob",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
