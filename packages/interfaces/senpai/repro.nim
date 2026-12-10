## senpai -- a terminal IRC client for bouncers that speak the IRCv3
## `chathistory` extension, such as soju (~delthas/senpai on sourcehut).
##
## ## Realizations
##
## * Nix: the `senpai` attribute of the catalog's pinned nixpkgs. That
##   revision carries 0.4.1, one release behind the 0.5.0 that
##   `packages/source/senpai` builds; the two meet when the pin moves.
## * From source: `packages/source/senpai`.
##
## Upstream publishes source archives only, no binaries, so there is no
## release-archive arm.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package senpai:
  provisioning:
    nixPackage "nixpkgs#senpai", executablePath = "bin/senpai",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
