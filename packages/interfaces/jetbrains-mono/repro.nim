## jetbrains-mono -- the JetBrains Mono monospaced font family (with its no-ligature JetBrains Mono NL sibling).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its
## realization is the source recipe at `packages/source/jetbrains-mono`, which
## installs upstream's release fonts under `usr/share/fonts`. The same
## package is the nixpkgs attribute `jetbrains-mono`.

import repro_project_dsl

package `jetbrains-mono`:
  discard
