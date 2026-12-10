## todo-txt-cli -- todo.txt-cli, the `todo.sh` manager for a plain-text
## todo.txt file.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization of its own: `packages/source/todo-txt-cli` installs
## upstream's release, and otherwise a profile naming it is realized from the
## host (PATH) or reported missing. Upstream publishes no prebuilt binaries
## (`todo.sh` is a Bash script). nixpkgs packages it as `todo-txt-cli`.

import repro_project_dsl

package `todo-txt-cli`:
  discard
