## tinyproxy -- tinyproxy, a light-weight HTTP/HTTPS proxy daemon.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/tinyproxy` realizes it from the upstream release source.
## Upstream publishes no prebuilt binaries, so this definition carries no
## archive realization.

import repro_project_dsl

package tinyproxy:
  executable tinyproxy:
    ## The proxy daemon.
    discard
