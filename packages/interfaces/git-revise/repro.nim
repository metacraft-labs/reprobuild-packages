## git-revise -- git-revise, a git subcommand that rewrites commits in memory
## (fixups, rewording, interactive revision of a branch) without touching the
## working tree.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes a pure-Python source distribution and no platform binaries, so
## this definition declares no archive realization: the from-source recipe
## `packages/source/git-revise` builds it against the catalog's Python, and
## otherwise a profile naming it is realized from the host (PATH) or reported
## missing. nixpkgs carries the same package as the attribute `git-revise`.

import repro_project_dsl

package `git-revise`:
  discard
