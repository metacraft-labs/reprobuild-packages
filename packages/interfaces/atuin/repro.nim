## atuin -- atuin, searchable shell history in SQLite with optional encrypted
## sync between machines.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/atuin`; this definition
## declares no binary realization yet. The Nix contribution catalog can map
## the nixpkgs attribute `atuin` to this name.
##
## Upstream publishes Linux x86_64 release binaries (cargo-dist archives with
## `.sha256` files on the GitHub release). They are not pinned here: an
## archive arm needs a digest taken from upstream's published checksums or
## from bytes downloaded and checked, and neither was available when this
## identity was added.

import repro_project_dsl

package atuin:
  discard
