## mcfly -- mcfly, shell history search ranked by a small neural network, kept
## on the local machine.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/mcfly`; this definition
## declares no binary realization yet. The Nix contribution catalog can map
## the nixpkgs attribute `mcfly` to this name.
##
## Upstream publishes Linux x86_64 release binaries (a musl tarball on the
## GitHub release). They are not pinned here: an archive arm needs a digest
## taken from upstream's published checksums or from bytes downloaded and
## checked, and neither was available when this identity was added.

import repro_project_dsl

package mcfly:
  discard
