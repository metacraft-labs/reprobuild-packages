## jalv -- jalv, the minimal LV2 host that runs one plugin as a JACK client,
## with console, GTK and Qt front ends.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/jalv` builds
## it, and the nixpkgs attribute of the same name is `jalv`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package jalv:
  discard
