## clifm -- the command line file manager: a shell-like file manager driven
## from its prompt rather than from a full-screen interface
## (https://github.com/leo-arch/clifm).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## It declares no release-archive realization: upstream publishes source
## only, no binaries. The from-source realization, at 1.29, is
## `packages/source/clifm`. Without a realization selected, a profile
## naming `clifm` is realized from the host (PATH) or reported missing.

import repro_project_dsl

package clifm:
  discard
