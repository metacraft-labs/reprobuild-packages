## taskwarrior -- Taskwarrior, the command-line task manager.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `taskwarrior3` attribute (`taskwarrior2`
## is the older 2.x line, whose data format 3.x replaced), and the source
## recipe `packages/source/taskwarrior` (`taskwarriorSource`), which builds
## 3.6.0 from upstream's release tarball with its Rust crate closure pinned
## beside it. Upstream publishes no prebuilt Linux binaries, so there is no
## archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package taskwarrior:
  provisioning:
    nixPackage "nixpkgs#taskwarrior3", executablePath = "bin/task",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
