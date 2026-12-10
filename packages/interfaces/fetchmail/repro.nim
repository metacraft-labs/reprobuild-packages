## fetchmail -- retrieves mail from POP3 and IMAP servers and forwards it
## to local delivery (fetchmail.info).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, so this definition declares no prebuilt
## realization: `packages/source/fetchmail` builds it from source. nixpkgs
## carries it as the attribute `fetchmail`.

import repro_project_dsl

package fetchmail:
  discard
