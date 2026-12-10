## broot -- broot, the tree navigator, with the `br` shell function for
## changing directory.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/broot`; this definition
## declares no binary realization yet. The Nix contribution catalog can map
## the nixpkgs attribute `broot` to this name.
##
## Upstream publishes Linux x86_64 release binaries (a zip of every platform's
## executable on the GitHub release). They are not pinned here: an archive arm
## needs a digest taken from upstream's published checksums or from bytes
## downloaded and checked, and neither was available when this identity was
## added.

import repro_project_dsl

package broot:
  discard
