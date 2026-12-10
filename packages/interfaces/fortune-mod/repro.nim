## fortune-mod -- `fortune`, which prints a random epigram, with the standard
## fortune databases and the `strfile`/`unstr` tools that index them.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Nixpkgs calls
## the same package `fortune`. Upstream publishes source releases only, no
## Linux x86_64 binaries, so this definition declares no archive
## realization; `packages/source/fortune-mod` builds it from the upstream
## release.

import repro_project_dsl

package `fortune-mod`:
  executable fortune:
    discard
  executable strfile:
    discard
  executable unstr:
    discard
