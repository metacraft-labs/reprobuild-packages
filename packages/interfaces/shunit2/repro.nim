## shunit2 -- shUnit2, the xUnit-style unit test framework for Bourne-shell
## scripts (kward/shunit2).
##
## The canonical identity of the package. Its one file, `shunit2`, is
## installed on `PATH` and is sourced, not run: a test script defines
## `test*` functions and ends with `. shunit2`. Upstream publishes source
## tags only, no release archives, so there is no archive realization. The
## from-source recipe `packages/source/shunit2` installs it.

import repro_project_dsl

package shunit2:
  executable shunit2:
    discard
