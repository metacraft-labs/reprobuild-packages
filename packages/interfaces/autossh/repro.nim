## autossh -- autossh, which starts ssh, watches the connection and restarts
## it when it dies or stops passing traffic, keeping tunnels up.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## (https://www.harding.motd.ca/autossh/) publishes source tarballs only, no
## binaries, so this definition declares no archive realization.
## `packages/source/autossh` builds it from the release tarball.

import repro_project_dsl

package autossh:
  executable autossh:
    discard
