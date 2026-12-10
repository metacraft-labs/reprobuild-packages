## GNU GLOBAL — the source code tagging system (`global`, `gtags`, `htags`,
## `gtags-cscope`).
##
## Upstream publishes source tarballs only, no prebuilt binaries, so the
## package is provisioned from the pinned nixpkgs; the from-source recipe
## `packages/source/global` builds the same tools from the release tarball.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package global:
  provisioning:
    nixPackage "nixpkgs#global", executablePath = "bin/global",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
