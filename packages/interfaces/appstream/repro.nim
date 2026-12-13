## appstream -- freedesktop AppStream metadata library and CLI (`libappstream`,
## `appstreamcli`).

import repro_project_dsl

package appstream:
  versions:
    "1.0.6":
      sourceRepository = "https://github.com/ximion/appstream"

  library libappstream:
    kind shared

  executable appstreamcli:
    discard
