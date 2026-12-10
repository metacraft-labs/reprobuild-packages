## discount -- David Parsons' Markdown implementation in C: `libmarkdown`
## and the `markdown`, `mkd2html` and `makepage` commands.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/discount`
## builds it, and the nixpkgs attribute of the same name is `discount`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package discount:
  discard
