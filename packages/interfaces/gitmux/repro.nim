## gitmux -- the git status of the current directory, formatted for the
## tmux status bar (https://github.com/arl/gitmux).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `gitmux`.
##
## ## Realizations
##
## `packages/source/gitmux` builds 0.11.5 from upstream's tag archive with the
## catalog's Go. Upstream also publishes Linux x86_64 release archives
## (`gitmux_v0.11.5_linux_amd64.tar.gz`, with `checksums.txt`). None is pinned
## here yet: a release arm needs a SHA-256 checked against the downloaded
## bytes.

import repro_project_dsl

package gitmux:
  executable gitmux:
    discard
