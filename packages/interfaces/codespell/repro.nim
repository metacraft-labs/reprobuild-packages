## codespell -- the checker for common misspellings in source code
## (codespell-project/codespell).
##
## Realizations:
##
## * Linux and macOS: the pinned nixpkgs' `codespell`
##   (`pkgs/by-name/co/codespell`), 2.4.1 at that revision.
## * From source: `packages/source/codespell` builds upstream's 2.4.3 sdist
##   and publishes the same `codespell` command. It runs on the `python3` on
##   PATH.
##
## Upstream publishes no platform binaries -- only the sdist and a
## pure-Python wheel on PyPI -- so there is no release-archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package codespell:
  provisioning:
    nixPackage "nixpkgs#codespell", executablePath = "bin/codespell",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
