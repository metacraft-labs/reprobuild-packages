## goat -- the Go ASCII Tool (blampe/goat): ASCII-art diagrams to SVG.
##
## The canonical identity of the package. `goat` reads a text diagram drawn
## with ASCII (or, with `-utf8`, box-drawing) characters -- lines, arrows,
## boxes, text -- and writes an SVG drawing of it, as a filter or with
## `-i`/`-o`.
##
## Realizations:
##
## * Nix: nixpkgs' `goat` attribute, at the pinned nixpkgs, which is this
##   program (homepage `github.com/blampe/goat`). The pin carries 0.2.0; the
##   from-source recipe `packages/source/goat` builds upstream's newest
##   release, 0.5.1, so the two realizations differ in version until the pin
##   moves. Other nixpkgs attributes whose command is also called `goat`
##   (`atproto-goat`, `goat-cli`) are different programs and are not this
##   package.
## * Source: `packages/source/goat`.
##
## No release archive is pinned: upstream publishes source tags only, no
## binaries (its one workflow runs the tests), so there is nothing to pin for
## Linux x86_64 or any other platform.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package goat:
  provisioning:
    nixPackage "nixpkgs#goat", executablePath = "bin/goat",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
