## md4c -- the fast SAX-like Markdown parser library in C (`libmd4c`), its
## HTML renderer (`libmd4c-html`) and the `md2html` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/md4c`
## builds it, and the nixpkgs attribute of the same name is `md4c`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package md4c:
  discard
