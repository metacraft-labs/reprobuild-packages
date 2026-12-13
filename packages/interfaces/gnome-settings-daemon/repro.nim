## gnome-settings-daemon -- GNOME desktop settings daemons (`gsd-*` libexec
## plugins, systemd user targets, and GSettings schemas).

import repro_project_dsl

package `gnome-settings-daemon`:
  versions:
    "49.1":
      sourceRepository = "https://gitlab.gnome.org/GNOME/gnome-settings-daemon"

  files gsdPlugins:
    discard
