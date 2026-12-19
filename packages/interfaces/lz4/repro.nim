## lz4 -- Extremely Fast Compression algorithm library and CLI (`liblz4`, `lz4`).

import repro_project_dsl

package lz4:
  versions:
    "1.10.0":
      sourceRepository = "https://github.com/lz4/lz4"

  library liblz4:
    kind shared

  executable lz4:
    discard
