## sysklogd -- sysklogd, the BSD-derived system log daemon `syslogd`, its
## RFC 5424 `logger` and the `libsyslog` client library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/sysklogd` builds it from the release
## tarball.

import repro_project_dsl

package sysklogd:
  executable syslogd:
    discard

  executable logger:
    discard
