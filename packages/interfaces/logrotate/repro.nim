## logrotate -- logrotate, which rotates, compresses and mails system logs.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/logrotate` builds it from the release
## tarball.

import repro_project_dsl

package logrotate:
  executable logrotate:
    discard
