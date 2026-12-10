## libsass -- LibSass, the C/C++ implementation of the Sass stylesheet
## compiler, as a shared library (`libsass.so`, `sass.h`, `libsass.pc`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## realization is the recipe at `packages/source/libsass`. Upstream publishes
## source tags only, so no release archive is pinned. The Nix contribution
## catalog (reprobuild-nix-packages) can map the nixpkgs attribute `libsass`
## to this name.

import repro_project_dsl

package `libsass`:
  discard
