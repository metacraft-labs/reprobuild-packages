## upower -- Power management daemon and client library (`upower-glib`,
## `upowerd`, `upower`).

import repro_project_dsl

package upower:
  versions:
    "1.90.7":
      sourceRepository = "https://gitlab.freedesktop.org/upower/upower"

  library `libupower-glib`:
    kind shared

  executable upower:
    discard
