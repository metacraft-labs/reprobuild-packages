## neverball -- Neverball and Neverputt, the tilt-the-floor ball-rolling
## game and its miniature-golf companion (Neverball/neverball).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/neverball`: both games, the
## `mapc` map compiler and the compiled level data. No release archive is
## pinned: upstream publishes no Linux x86_64 binaries.

import repro_project_dsl

package neverball:
  versions:
    "1.6.0":
      sourceRepository = "https://github.com/Neverball/neverball"

  executable neverball:
    ## The ball-rolling game.
    discard

  executable neverputt:
    ## The miniature-golf game.
    discard

  executable mapc:
    ## The map compiler: turns a `.map` level into the `.sol` the games load.
    discard
