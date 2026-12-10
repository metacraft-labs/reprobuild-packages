## bzip3 -- bzip3, a block-sorting compressor in the line of bzip2, and its
## `libbzip3` library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no archive realization; `packages/source/bzip3` builds it from the
## upstream release tarball. The Nix contribution catalog
## (reprobuild-nix-packages) can map the nixpkgs attribute `bzip3` to this
## name.

import repro_project_dsl

package bzip3:
  discard
