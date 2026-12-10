## runit -- runit, the init scheme and service supervisor: `runit` and
## `runit-init` for stage 1-3, `runsvdir` and `runsv` to supervise, `sv` to
## control services, `svlogd` to log, `chpst` to set a process's state, and
## `runsvchdir` and `utmpset`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/runit` builds it from the release tarball.

import repro_project_dsl

package runit:
  executable chpst:
    discard

  executable runit:
    discard

  executable `runit-init`:
    discard

  executable runsv:
    discard

  executable runsvchdir:
    discard

  executable runsvdir:
    discard

  executable sv:
    discard

  executable svlogd:
    discard

  executable utmpset:
    discard
