## mpop -- a POP3 mail retriever (marlam.de/mpop).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, so this definition declares no prebuilt
## realization: `packages/source/mpop` builds it from source. nixpkgs
## carries it as the attribute `mpop`.

import repro_project_dsl

package mpop:
  discard
