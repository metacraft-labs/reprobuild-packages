## cronie -- cronie, the cron daemon `crond` with `crontab`, `cronnext` and
## the integrated `anacron`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/cronie` builds it from the release tarball.

import repro_project_dsl

package cronie:
  executable crond:
    discard

  executable crontab:
    discard

  executable cronnext:
    discard

  executable anacron:
    discard
