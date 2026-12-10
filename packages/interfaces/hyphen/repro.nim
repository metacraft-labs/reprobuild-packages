## hyphen -- the Hyphen hyphenation library (`libhyphen`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 binary archive, so this definition declares no
## archive arm; the source recipe at `packages/source/hyphen` builds it.

import repro_project_dsl

package `hyphen`:
  discard
