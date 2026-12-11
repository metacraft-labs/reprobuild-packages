## libarchive -- Multi-format archive and compression library (`libarchive`).

import repro_project_dsl

package libarchive:
  versions:
    "3.7.7":
      sourceRepository = "https://github.com/libarchive/libarchive"

  library libarchive:
    kind shared
