## memtester -- memtester, the userspace memory subsystem tester.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes only source tarballs; the source recipe
## `packages/source/memtester` builds it. The nixpkgs attribute of the same
## program is `memtester`.

import repro_project_dsl

package memtester:
  discard
