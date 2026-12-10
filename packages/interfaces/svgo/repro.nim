## svgo -- SVGO, the SVG optimizer, and its `svgo` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/svgo`
## builds it, and the nixpkgs attribute of the same name is `svgo`.
## Upstream publishes it only as an npm package of platform-neutral
## JavaScript, so no Linux binary archive is pinned.

import repro_project_dsl

package svgo:
  discard
