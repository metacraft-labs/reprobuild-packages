## gitoxide -- gitoxide, a pure-Rust implementation of git: the `gix`
## plumbing command and the `ein` porcelain command
## (https://github.com/GitoxideLabs/gitoxide).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Both commands
## are part of it: one build of the `gitoxide` crate produces the two
## executables.
##
## ## Realizations
##
## `packages/source/gitoxide` builds it from the crates.io release.
##
## No release-archive arm is declared yet. Upstream attaches `max-pure`
## Linux x86_64 archives (gnu and musl) to its GitHub releases, with their
## digests in one `hashes.sha256` asset, and none of them has been pinned
## here yet.

import repro_project_dsl

package gitoxide:
  executable gix:
    discard

  executable ein:
    discard
