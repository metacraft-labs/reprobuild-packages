## libportal -- GIO-style async APIs for Flatpak / XDG Desktop Portals
## (`libportal`, `libportal-gtk4`).

import repro_project_dsl

package libportal:
  versions:
    "0.9.1":
      sourceRepository = "https://github.com/flatpak/libportal"

  library libportal:
    kind shared
