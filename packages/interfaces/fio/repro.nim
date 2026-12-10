## fio -- fio, the flexible I/O tester that runs storage benchmarks described
## by job files.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares no
## provisioning arm: upstream publishes no Linux binary to pin, and no Nix
## contribution maps it yet (the nixpkgs attribute is `fio`). The source recipe
## `packages/source/fio` builds the `fio` command from upstream's release.

import repro_project_dsl

package fio:
  discard
