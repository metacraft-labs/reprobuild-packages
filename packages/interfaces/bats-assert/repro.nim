## bats-assert -- the assertion library for Bats (bats-core/bats-assert):
## `assert_success`, `assert_failure`, `assert_output`, `assert_line`,
## `assert_equal`, `assert_regex` and their `refute_*` counterparts.
##
## The canonical identity of the package. It provides no command: a test
## loads it with `bats_load_library bats-assert` after loading
## `bats-support`, whose functions it calls. Upstream publishes source tags
## only, no release archives, so there is no archive realization. The
## from-source recipe `packages/source/bats-assert` installs it.

import repro_project_dsl

package `bats-assert`:
  discard
