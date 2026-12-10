## sratom -- sratom, the C library that serialises LV2 atoms to and from
## RDF.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/sratom` builds
## it, and the nixpkgs attribute of the same name is `sratom`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package sratom:
  discard
