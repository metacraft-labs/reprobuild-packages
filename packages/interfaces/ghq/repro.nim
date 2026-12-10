## ghq -- remote repository clones, organised by host and path
## (https://github.com/x-motemen/ghq).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `ghq`.
##
## ## Realizations
##
## `packages/source/ghq` builds 1.11.2 from upstream's tag archive with the
## catalog's Go. Upstream also publishes Linux x86_64 release archives
## (`ghq_linux_amd64.zip`), with SHA-1 sums only. None is pinned here: the
## release host refused the session that added this identity, so no archive
## could be downloaded and checked, and a `tarball` arm needs a SHA-256 of
## bytes someone has verified.

import repro_project_dsl

package ghq:
  executable ghq:
    discard
