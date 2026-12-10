## pikchr -- the PIC-like diagram language of Fossil and the SQLite
## documentation (https://pikchr.org).
##
## The canonical identity of the package: the `pikchr` command, which reads a
## Pikchr script and writes the diagram as SVG (`--svg-only`) or as an HTML
## page around it.
##
## Realizations:
##
## * Nix: nixpkgs' `pikchr` attribute, at the pinned nixpkgs. That is a trunk
##   snapshot, `0-unstable-2025-02-28` (check-in `b7fbd56c4eb82ab9`), not a
##   release: upstream has tagged one release, 1.0.0, and nixpkgs follows
##   trunk.
## * Source: `packages/source/pikchr`, which builds the 1.0.0 release.
##
## No release archive is pinned: upstream publishes source only (a Fossil
## repository and its tarballs), no binaries for Linux x86_64 or any other
## platform.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package pikchr:
  provisioning:
    nixPackage "nixpkgs#pikchr", executablePath = "bin/pikchr",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
