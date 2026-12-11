## gnome-autoar -- GLib wrapper around libarchive (`gnome-autoar-0`).

import repro_project_dsl

package `gnome-autoar`:
  versions:
    "0.4.5":
      sourceRepository = "https://gitlab.gnome.org/GNOME/gnome-autoar"

  library `libgnome-autoar`:
    kind shared
