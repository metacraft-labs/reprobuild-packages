## gitmux -- the git status of the current directory, formatted for the
## tmux status bar (https://github.com/arl/gitmux).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `gitmux`.
##
## ## Realizations
##
## `packages/source/gitmux` builds 0.11.5 from upstream's tag archive with
## the catalog's Go. Upstream also publishes Linux x86_64 release archives
## (`gitmux_v0.11.5_linux_amd64.tar.gz`, with `checksums.txt`). None is
## pinned here: the release host refused the session that added this
## identity, so neither the checksums nor the archive could be read and
## checked.

import repro_project_dsl

package gitmux:
  executable gitmux:
    discard
