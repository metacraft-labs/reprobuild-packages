## vcsh -- Version Control System for `$HOME`: several git repositories
## sharing one home directory as their work tree
## (https://github.com/RichiH/vcsh).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `vcsh`.
##
## ## Realizations
##
## `packages/source/vcsh` builds 2.0.10 from upstream's release archive.
## Upstream publishes source archives only (the command is a shell script),
## so no `tarball` arm is declared.

import repro_project_dsl

package vcsh:
  executable vcsh:
    discard
