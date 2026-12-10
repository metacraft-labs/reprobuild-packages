## lowdown -- the Markdown translator to HTML, roff (man and ms), LaTeX,
## Gemini and the terminal: the `lowdown` and `lowdown-diff` commands and
## `liblowdown`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/lowdown`
## builds it, and the nixpkgs attribute of the same name is `lowdown`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package lowdown:
  discard
