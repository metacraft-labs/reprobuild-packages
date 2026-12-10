## dtrx -- dtrx ("Do The Right Extraction"), one command that extracts most
## archive formats into a single new directory.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes a pure Python package on PyPI, not a binary, so this definition
## declares no archive realization; `packages/source/dtrx` builds it from the
## sdist. The Nix contribution catalog (reprobuild-nix-packages) can map the
## nixpkgs attribute `dtrx` to this name.

import repro_project_dsl

package dtrx:
  discard
