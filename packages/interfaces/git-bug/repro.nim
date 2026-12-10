## git-bug -- distributed, offline-first issue tracking stored in the
## repository's own git objects (https://github.com/git-bug/git-bug).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `git-bug`, which git also runs as `git bug`.
##
## ## Realizations
##
## `packages/source/git-bug` builds 0.12.0 from upstream's tag archive with
## the catalog's Go, without the web UI (see that recipe). Upstream also
## publishes Linux x86_64 release archives and binaries
## (`git-bug_linux_amd64.tar.gz`, with `checksums.txt`). None is pinned
## here: the release host refused the session that added this identity, so
## neither the checksums nor the archives could be read and checked.

import repro_project_dsl

package `git-bug`:
  executable `git-bug`:
    discard
