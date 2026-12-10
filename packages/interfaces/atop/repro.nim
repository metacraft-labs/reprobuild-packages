## atop -- atop, the Linux system and process monitor that also records
## its samples to a raw log for later replay.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, no prebuilt binaries, so this definition
## declares no archive realization. The from-source realization is
## `packages/source/atop`; without it a profile naming the package is
## realized from the host (PATH) or reported missing.

import repro_project_dsl

package atop:
  discard
