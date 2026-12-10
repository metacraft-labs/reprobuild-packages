## libkdegames -- the library that KDE games share (`KDEGames6`): card decks,
## themes, highscores, sound and the game views.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. KDE publishes
## source releases only, so no release archive is pinned. The from-source
## realization is `packages/source/libkdegames`.

import repro_project_dsl

package libkdegames:
  library libKDEGames6:
    discard
