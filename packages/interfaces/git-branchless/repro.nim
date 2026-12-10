## git-branchless -- git-branchless, a branchless workflow for git: the
## smartlog commit graph, `git undo`, stacked-commit moves and syncs, and
## revset queries, all behind one `git-branchless` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no archive realization yet: the from-source recipe
## `packages/source/git-branchless` builds it with the catalog's Rust
## toolchain, and otherwise a profile naming it is realized from the host
## (PATH) or reported missing. Upstream also uploads static Linux builds to
## its GitHub releases (x86_64 as
## `git-branchless-v0.11.1-x86_64-unknown-linux-musl.tar.gz`) but publishes
## no checksum for them; none is pinned here until one is verified. nixpkgs
## carries the same package as the attribute `git-branchless`.

import repro_project_dsl

package `git-branchless`:
  discard
