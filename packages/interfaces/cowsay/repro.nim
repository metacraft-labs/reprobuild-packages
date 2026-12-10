## cowsay -- the talking (`cowsay`) and thinking (`cowthink`) ASCII-art cow,
## with its collection of cow files.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The commands
## are one Perl script; upstream publishes no Linux x86_64 binaries, so this
## definition declares no archive realization. `packages/source/cowsay`
## installs it from the upstream release.

import repro_project_dsl

package cowsay:
  executable cowsay:
    discard
  executable cowthink:
    discard
