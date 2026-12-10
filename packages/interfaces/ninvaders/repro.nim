## ninvaders -- nInvaders, a Space Invaders clone for the terminal, built
## on ncurses.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, no Linux binaries, so this definition
## carries no archive realization: `packages/source/ninvaders` builds the
## program from the upstream release, and a profile without that recipe
## realizes it from the host (PATH) or reports it missing.

import repro_project_dsl

package ninvaders:
  executable ninvaders:
    discard
