## bpytop -- bpytop, the Python resource monitor (btop's predecessor).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes the script and its themes as source only, so this definition
## declares no archive realization. The from-source realization is
## `packages/source/bpytop`; without it a profile naming the package is
## realized from the host (PATH) or reported missing.

import repro_project_dsl

package bpytop:
  discard
