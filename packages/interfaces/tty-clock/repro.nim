## tty-clock -- tty-clock, a full-screen digital clock for the terminal.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no provisioning of its own: the source recipe
## `packages/source/tty-clock` builds upstream's release. Upstream publishes
## no Linux binaries, so there is no archive realization.

import repro_project_dsl

package `tty-clock`:
  discard
