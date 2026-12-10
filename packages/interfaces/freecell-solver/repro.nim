## freecell-solver -- Shlomi Fish's FreeCell Solver: the `fc-solve` command
## and the `libfreecell-solver` library that KPatience links for hints.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so no release archive is pinned. The
## from-source realization is `packages/source/freecell-solver`.

import repro_project_dsl

package `freecell-solver`:
  executable `fc-solve`:
    discard

  library `libfreecell-solver`:
    discard
