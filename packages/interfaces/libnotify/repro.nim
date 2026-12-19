## libnotify -- Desktop notification client library and CLI (`libnotify`,
## `notify-send`).

import repro_project_dsl

package libnotify:
  versions:
    "0.8.9":
      sourceRepository = "https://gitlab.gnome.org/GNOME/libnotify"

  library libnotify:
    kind shared

  executable `notify-send`:
    discard
