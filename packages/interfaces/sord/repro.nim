## sord -- sord, the in-memory RDF quad store C library built on serd, and
## its `sordi` and `sord_validate` tools.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/sord` builds
## it, and the nixpkgs attribute of the same name is `sord`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package sord:
  discard
