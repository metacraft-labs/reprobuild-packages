## sl -- the steam locomotive that crosses the terminal when `ls` is
## mistyped.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source only, no Linux x86_64 binaries, so this definition
## declares no archive realization; `packages/source/sl` builds the `sl`
## command from source.

import repro_project_dsl

package sl:
  executable sl:
    discard
