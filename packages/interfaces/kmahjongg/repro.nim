## kmahjongg -- KMahjongg, KDE's Mahjong solitaire game.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. KDE publishes
## source releases only, so no release archive is pinned. The from-source
## realization is `packages/source/kmahjongg`; its tile sets and layouts come
## from `libkmahjongg`.

import repro_project_dsl

package kmahjongg:
  executable kmahjongg:
    discard
