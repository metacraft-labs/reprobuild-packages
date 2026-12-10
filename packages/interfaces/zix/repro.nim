## zix -- zix, the small portable C data-structure and system library
## (`zix-0`) that serd, sord and lilv build on.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/zix` builds
## it, and the nixpkgs attribute of the same name is `zix`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package zix:
  discard
