## libsodium -- libsodium, the portable NaCl-derived cryptography library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs and Windows builds only, so this definition
## declares no archive realization: `packages/source/libsodium` builds it
## from upstream's release tarball, and a profile naming it is otherwise
## realized from the host or reported missing.

import repro_project_dsl

package libsodium:
  discard
