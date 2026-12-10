## recode -- the charset converter: the `recode` command and the `librecode`
## C library that fortune-mod links to re-encode its cookie files.
##
## The canonical identity of the package, so that profiles, recipes and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, no Linux x86_64 binaries, so this
## definition declares no archive realization; `packages/source/recode`
## builds both from the upstream release.

import repro_project_dsl

package recode:
  executable recode:
    discard
  library librecode:
    kind shared
