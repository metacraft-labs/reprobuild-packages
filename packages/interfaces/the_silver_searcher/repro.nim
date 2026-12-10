## the_silver_searcher -- the Silver Searcher (`ag`), a code-searching
## tool similar to ack, built for speed.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The name is
## upstream's project and tarball name; the command it installs is `ag`.
## Upstream publishes source releases only, so this definition declares no
## archive realization. The from-source realization is
## `packages/source/the_silver_searcher`; otherwise a profile naming it is
## realized from the host (PATH) or reported missing.

import repro_project_dsl

package the_silver_searcher:
  discard
