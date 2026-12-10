## kpat -- KPatience, KDE's solitaire card games: Klondike, FreeCell, Spider,
## Forty and Eight, Golf, Yukon and others.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. KDE publishes
## source releases only, so no release archive is pinned. The from-source
## realization is `packages/source/kpat`, which builds the FreeCell and Black
## Hole solvers in (`freecell-solver`, `black-hole-solver`) for hints and
## winnable deals.

import repro_project_dsl

package kpat:
  executable kpat:
    discard
