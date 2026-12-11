## geoclue -- D-Bus geolocation client library (`libgeoclue-2.0`).

import repro_project_dsl

package geoclue:
  versions:
    "2.7.2":
      sourceRepository = "https://gitlab.freedesktop.org/geoclue/geoclue"

  library libgeoclue:
    kind shared
