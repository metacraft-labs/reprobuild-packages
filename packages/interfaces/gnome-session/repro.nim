## gnome-session -- the GNOME session manager (`gnome-session`,
## `gnome-session-ctl`, systemd user targets, and Wayland session entries).

import repro_project_dsl

package `gnome-session`:
  versions:
    "49.3":
      sourceRepository = "https://gitlab.gnome.org/GNOME/gnome-session"

  executable `gnome-session`:
    discard
