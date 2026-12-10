## cmark -- the CommonMark reference implementation: the `libcmark` C
## library and the `cmark` command, which renders CommonMark to HTML, XML,
## man, LaTeX or normalized CommonMark.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/cmark`
## builds it, and the nixpkgs attribute of the same name is `cmark`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package cmark:
  discard
