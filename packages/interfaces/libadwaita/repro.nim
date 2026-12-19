## libadwaita -- Building blocks for modern GNOME GTK4 applications
## (`libadwaita-1`).

import repro_project_dsl

package libadwaita:
  versions:
    "1.6.10":
      sourceRepository = "https://gitlab.gnome.org/GNOME/libadwaita"

  library libadwaita:
    kind shared
