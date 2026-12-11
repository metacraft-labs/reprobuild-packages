## mg -- Mg, the micro Emacs-style editor maintained by OpenBSD, in its
## portable Linux form (github.com/hboetes/mg).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: upstream publishes no Linux x86_64
## binary for the current release. The from-source recipe
## `packages/source/mg` builds it; otherwise a profile naming it is realized
## from the host (PATH) or reported missing. Nixpkgs carries the same program
## as the attribute `mg`.

import repro_project_dsl

package mg:
  discard
