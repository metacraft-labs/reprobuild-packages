## ii -- suckless's FIFO- and filesystem-based IRC client
## (https://tools.suckless.org/ii/).
##
## ii holds one connection to one IRC server and exposes the server and
## each joined channel as a directory with an `in` FIFO and an `out` log,
## so it is driven from a shell, an editor or a script instead of from a
## screen of its own.
##
## ## Realizations
##
## * Nix: the `ii` attribute of the catalog's pinned nixpkgs, which carries
##   2.0, the release `packages/source/ii` builds.
## * From source: `packages/source/ii`, upstream's 2.0 release tarball built
##   with upstream's own Makefile.
##
## Upstream publishes source tarballs only, no binaries, so there is no
## release-archive arm.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ii:
  provisioning:
    nixPackage "nixpkgs#ii", executablePath = "bin/ii",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
