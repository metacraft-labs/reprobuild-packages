## gnome-console -- GNOME Console (`kgx`), the GTK4/libadwaita terminal
## emulator for GNOME 47.

import repro_project_dsl

package `gnome-console`:
  versions:
    "47.2.1":
      sourceRepository = "https://gitlab.gnome.org/GNOME/console"

  executable kgx:
    discard
