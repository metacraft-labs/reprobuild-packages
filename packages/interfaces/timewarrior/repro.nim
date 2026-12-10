## timewarrior -- Timewarrior, the command-line time tracker.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `timewarrior` attribute, and the source
## recipe `packages/source/timewarrior` (`timewarriorSource`), which builds
## 1.10.0 from upstream's release tarball. Upstream publishes no prebuilt
## Linux binaries, so there is no archive realization.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package timewarrior:
  provisioning:
    nixPackage "nixpkgs#timewarrior", executablePath = "bin/timew",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
