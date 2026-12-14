## GNU GLOBAL — the source code tagging system (`global`, `gtags`, `htags`,
## `gtags-cscope`).
##
## Upstream publishes source tarballs only, no prebuilt binaries, so the
## package is provisioned from the pinned nixpkgs; the from-source recipe
## `packages/source/global` builds the same tools from the release tarball.
## The Nix arm realizes nixpkgs' GLOBAL at the catalog's canonical nixpkgs
## pin, which is 6.6.14; the from-source recipe builds 6.7.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package global:
  provisioning:
    nixPackage "nixpkgs#global", executablePath = "bin/global",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
