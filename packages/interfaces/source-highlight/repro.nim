## source-highlight -- GNU Source-highlight, the source code colourizer
## (`source-highlight`, `src-hilite-lesspipe.sh` and the
## `libsource-highlight` C++ library).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## recipe, `packages/source/source-highlight`, builds upstream's GNU release.
## This definition declares no archive realization: GNU publishes source
## tarballs only. nixpkgs names the package `source-highlight`.

import repro_project_dsl

package `source-highlight`:
  discard
