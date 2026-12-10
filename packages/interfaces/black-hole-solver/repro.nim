## black-hole-solver -- Shlomi Fish's solver for the Black Hole, Golf and All
## in a Row solitaire games: the `black-hole-solve` command and the
## `libblack_hole_solver` library that KPatience links for hints.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so no release archive is pinned. The
## from-source realization is `packages/source/black-hole-solver`.

import repro_project_dsl

package `black-hole-solver`:
  executable `black-hole-solve`:
    discard

  library libblack_hole_solver:
    discard
