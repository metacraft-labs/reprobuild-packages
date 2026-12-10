## btrbk -- btrbk, the btrfs snapshot and send/receive backup tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. btrbk is one
## Perl script and upstream publishes no binary builds, so this definition
## declares no archive realization: `packages/source/btrbk` installs it from
## upstream's release tarball, and a profile naming it is otherwise realized
## from the host (PATH) or reported missing.

import repro_project_dsl

package btrbk:
  discard
