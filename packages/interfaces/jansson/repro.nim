## jansson -- jansson, the C library for encoding, decoding and manipulating
## JSON data.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt binaries, so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH) or
## reported missing. `packages/source/jansson` builds it from source. Nixpkgs
## and Spack both name it `jansson`.

import repro_project_dsl

package jansson:
  discard
