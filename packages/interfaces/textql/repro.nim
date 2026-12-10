## textql -- runs SQL over CSV and TSV files by loading them into SQLite
## (https://github.com/dinedal/textql).
##
## ## Realizations
##
## * Nixpkgs, at the catalog's pinned revision, which builds upstream's
##   commit `fca00ecc` (2021-07-06) and labels it `unstable-2021-07-06`.
##   Upstream's `VERSION` file reads 2.0.3 at that commit, so the arm
##   declares 2.0.3, as `packages/source/textql` does for the same tree.
## * `packages/source/textql` builds that commit from upstream's archive.
##
## Upstream publishes no release binaries, so there is no archive arm.
##
## Every arm declares its version, because the engine offers an arm without
## one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TextqlNixpkgsVersion* = "2.0.3"

package textql:
  provisioning:
    nixPackage "nixpkgs#textql", executablePath = "bin/textql",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash,
      version = TextqlNixpkgsVersion
