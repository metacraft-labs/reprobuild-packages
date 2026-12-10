## yamllint -- the linter for YAML files (adrienverge/yamllint).
##
## Realizations:
##
## * Linux and macOS: the pinned nixpkgs' top-level `yamllint`
##   (`toPythonApplication python3Packages.yamllint`), 1.37.1 at that
##   revision.
## * From source: `packages/source/yamllint` builds upstream's 1.38.0 sdist
##   with PyYAML and pathspec from the catalog's own recipes, and publishes
##   the same `yamllint` command. It runs on the `python3` on PATH.
##
## Upstream publishes no platform binaries -- only the sdist and a
## pure-Python wheel on PyPI -- so there is no release-archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package yamllint:
  provisioning:
    nixPackage "nixpkgs#yamllint", executablePath = "bin/yamllint",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
