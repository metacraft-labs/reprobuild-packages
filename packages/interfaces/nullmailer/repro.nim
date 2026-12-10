## nullmailer -- a relay-only mail transfer agent (untroubled.org/nullmailer).
##
## nullmailer queues local mail and forwards all of it to one or more
## smarthosts, so cron jobs and scripts on a machine without a full MTA can
## still send mail through its `sendmail` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, so this definition declares no prebuilt
## realization: `packages/source/nullmailer` builds it from source. nixpkgs
## carries it as the attribute `nullmailer`.

import repro_project_dsl

package nullmailer:
  discard
