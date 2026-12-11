## lv2 -- the LV2 audio plugin specification: its C headers, Turtle
## vocabularies and the `lv2.pc` pkg-config file.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/lv2` builds
## it, and the nixpkgs attribute of the same name is `lv2`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package lv2:
  discard
