## serie -- a terminal viewer for a git repository's commit graph
## (https://github.com/lusingander/serie). The command is `serie`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## `packages/source/serie` builds it from the crates.io release.
##
## No release-archive arm is declared yet. Upstream attaches Linux x86_64
## archives (gnu and musl, each holding only `serie`) to its GitHub
## releases, without a checksum file, and none has been pinned by a digest
## computed over downloaded bytes.

import repro_project_dsl

package serie:
  executable serie:
    discard
