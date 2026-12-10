## snooze -- snooze, which waits until a given time and then runs a command;
## a small replacement for cron jobs under a process supervisor.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/snooze` builds it from the release
## tarball.

import repro_project_dsl

package snooze:
  executable snooze:
    discard
