## yadm -- Yet Another Dotfiles Manager (https://yadm.io/,
## https://github.com/yadm-dev/yadm).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `yadm`.
##
## ## Realizations
##
## `packages/source/yadm` installs 3.5.0 from upstream's tag archive.
## Upstream publishes no release archives (the program is one bash script),
## so no `tarball` arm is declared.

import repro_project_dsl

package yadm:
  executable yadm:
    discard
