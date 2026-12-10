## lhasa -- Lhasa, the free replacement for the Unix LHA tool: the `lha`
## command, which lists, tests and extracts `.lzh` and `.lzs` archives, and
## the `liblhasa` library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## releases source tarballs, so this definition declares no archive
## realization; `packages/source/lhasa` builds it from the release tarball.
## The Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `lhasa` to this name.

import repro_project_dsl

package lhasa:
  discard
