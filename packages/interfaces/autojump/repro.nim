## autojump -- autojump, the `cd` command that learns which directories you
## use and jumps to them by a fragment of their name.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source only (a Python program and its shell hooks), so this
## definition declares no archive realization. The from-source realization is
## the recipe under `packages/source/autojump`; otherwise a profile naming the
## package is realized from the host (PATH) or reported missing.

import repro_project_dsl

package autojump:
  discard
