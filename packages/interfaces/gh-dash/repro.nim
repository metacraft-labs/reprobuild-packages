## gh-dash -- a terminal dashboard for GitHub pull requests and issues
## (https://github.com/dlvhdr/gh-dash).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## one command, `gh-dash`; installed as a `gh` extension the same program
## runs as `gh dash`.
##
## ## Realizations
##
## `packages/source/gh-dash` builds 4.25.2 from upstream's tag archive with
## the catalog's Go. Upstream also publishes a Linux x86_64 release binary
## (`gh-dash_v4.25.2_linux-amd64`, with `checksums.txt`). None is pinned
## here: the release host refused the session that added this identity, so
## neither the checksums nor the binary could be read and checked.

import repro_project_dsl

package `gh-dash`:
  executable `gh-dash`:
    discard
