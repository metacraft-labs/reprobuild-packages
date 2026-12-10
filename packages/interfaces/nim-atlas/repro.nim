## nim-atlas -- Atlas, the Nim workspace and package cloner
## (nim-lang/atlas). Its executables are `atlas` and `atlas-run`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The name is
## the Nixpkgs attribute (`nim-atlas`): a bare `atlas` names unrelated
## tools elsewhere (a database schema tool, the ATLAS linear-algebra
## library). Upstream's release archives are not pinned here yet, so this
## definition declares no archive realization;
## `packages/source/nim-atlas` builds it from source.

import repro_project_dsl

package `nim-atlas`:
  discard
