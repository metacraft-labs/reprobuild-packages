## c2nim -- the C/C++ header to Nim translator (nim-lang/c2nim).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no binaries, so this definition declares no archive
## realization; `packages/source/c2nim` builds it from source. Nixpkgs
## carries it as the attribute `c2nim`.

import repro_project_dsl

package c2nim:
  discard
