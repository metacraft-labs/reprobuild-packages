## fira-code -- the Fira Code typeface, a monospaced font with programming ligatures.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its realization
## is the source recipe at `packages/source/fira-code`, which installs upstream's
## released font files; upstream publishes no per-platform binary archive, so
## this definition declares no archive arm. A Nix contribution catalog
## (reprobuild-nix-packages) can realize it from the nixpkgs attribute
## `fira-code` by targeting this name.

import repro_project_dsl

package `fira-code`:
  discard
