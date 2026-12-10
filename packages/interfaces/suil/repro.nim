## suil -- suil, the C library that embeds LV2 plugin user interfaces in a
## host whose toolkit differs from the plugin UI toolkit.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/suil` builds
## it, and the nixpkgs attribute of the same name is `suil`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package suil:
  discard
