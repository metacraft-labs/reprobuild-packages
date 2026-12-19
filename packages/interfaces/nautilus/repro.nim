## nautilus -- GNOME Files (`nautilus`), the GTK4/libadwaita file manager
## for GNOME 47.

import repro_project_dsl

package nautilus:
  versions:
    "47.6":
      sourceRepository = "https://gitlab.gnome.org/GNOME/nautilus"

  executable nautilus:
    discard
