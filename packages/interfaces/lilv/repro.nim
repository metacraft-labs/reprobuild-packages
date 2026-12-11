## lilv -- lilv, the LV2 plugin host library (`lilv-0`) and its `lv2ls`,
## `lv2info`, `lv2apply` and `lv2bench` tools.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/lilv` builds
## it, and the nixpkgs attribute of the same name is `lilv`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package lilv:
  discard
