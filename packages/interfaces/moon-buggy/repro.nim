## moon-buggy -- Moon-Buggy, a curses game: drive a buggy across the
## moon's surface, jumping craters and shooting rocks.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, no Linux binaries, so this definition
## carries no archive realization: `packages/source/moon-buggy` builds the
## program from the upstream release, and a profile without that recipe
## realizes it from the host (PATH) or reports it missing.

import repro_project_dsl

package `moon-buggy`:
  executable `moon-buggy`:
    discard
