## libkmahjongg -- the tile sets, backgrounds and rendering code of KDE's
## Mahjong games (`KMahjongglib6`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. KDE publishes
## source releases only, so no release archive is pinned. The from-source
## realization is `packages/source/libkmahjongg`.

import repro_project_dsl

package libkmahjongg:
  library libKMahjongg6:
    discard
