## ccze -- CCZE, the robust log colorizer: it reads log lines on standard
## input and colours them by their recognised format (syslog, Apache,
## Postfix, Squid and others).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## published source releases only, so this definition declares no archive
## realization. The from-source realization is `packages/source/ccze`;
## otherwise a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package ccze:
  discard
