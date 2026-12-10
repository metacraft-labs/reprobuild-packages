## sysbench -- sysbench, the scriptable multi-threaded benchmark for CPU,
## memory, threads, mutexes and file I/O, driven by Lua scripts.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares no
## provisioning arm: upstream publishes no Linux binary archive to pin, and no
## Nix contribution maps it yet (the nixpkgs attribute is `sysbench`). The
## source recipe `packages/source/sysbench` builds the `sysbench` command from
## upstream's release.

import repro_project_dsl

package sysbench:
  discard
