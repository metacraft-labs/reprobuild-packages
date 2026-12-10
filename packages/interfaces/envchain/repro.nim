## envchain -- envchain, which runs commands with environment variables kept
## in the desktop secret store (the Secret Service on Linux).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt archives, so this definition declares no archive
## realization; the catalog's source recipe (packages/source/envchain)
## builds it. Nixpkgs carries the package as the attribute `envchain`.

import repro_project_dsl

package envchain:
  discard
