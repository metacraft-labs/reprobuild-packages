## bats-core -- the Bash Automated Testing System (bats-core/bats-core): runs
## `.bats` files, each a Bash script whose `@test` blocks are TAP test cases.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The command it
## provides is `bats`; Nixpkgs, Spack, Debian and Fedora call the package
## `bats`, Homebrew `bats-core`, which is the name used here.
##
## Upstream publishes source tags only, no release archives, so there is no
## archive realization. The from-source recipe `packages/source/bats-core`
## builds it. The helper libraries `bats-support` and `bats-assert` are
## separate packages.

import repro_project_dsl

package `bats-core`:
  executable bats:
    discard
