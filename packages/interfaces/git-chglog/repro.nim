## git-chglog -- a CHANGELOG generator driven by a repository's tags and
## commit messages (https://github.com/git-chglog/git-chglog).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `git-chglog`.
##
## ## Realizations
##
## `packages/source/git-chglog` builds 0.15.4 from upstream's tag archive with
## the catalog's Go. Upstream also publishes Linux x86_64 release archives
## (`git-chglog_0.15.4_linux_amd64.tar.gz`, with `checksums.txt`). None is
## pinned here yet: a release arm needs a SHA-256 checked against the
## downloaded bytes.

import repro_project_dsl

package `git-chglog`:
  executable `git-chglog`:
    discard
