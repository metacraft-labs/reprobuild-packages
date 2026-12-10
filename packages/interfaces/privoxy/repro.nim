## privoxy -- Privoxy, the filtering, non-caching web proxy.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/privoxy` realizes it from the upstream release source.
## Upstream publishes Linux builds only as Debian packages, not as archives,
## so this definition carries no archive realization.

import repro_project_dsl

package privoxy:
  executable privoxy:
    ## The proxy daemon.
    discard
