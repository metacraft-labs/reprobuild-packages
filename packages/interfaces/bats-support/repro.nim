## bats-support -- the supporting library of the Bats helper libraries
## (bats-core/bats-support): failure output formatting (`batslib_err`,
## `batslib_print_kv_*`, `batslib_decorate`), `fail`, and the language helpers
## that `bats-assert` and the other helper libraries build on.
##
## The canonical identity of the package. It provides no command: a test
## loads it with `bats_load_library bats-support`, which searches
## `BATS_LIB_PATH`. Upstream publishes source tags only, no release archives,
## so there is no archive realization. The from-source recipe
## `packages/source/bats-support` installs it.

import repro_project_dsl

package `bats-support`:
  discard
