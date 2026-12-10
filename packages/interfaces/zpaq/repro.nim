## zpaq -- zpaq, a journaling, deduplicating archiver for incremental
## backups.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## release carries Windows executables only, so this definition declares no
## Linux archive realization; `packages/source/zpaq` builds it from source.
## The Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `zpaq` to this name.

import repro_project_dsl

package zpaq:
  discard
