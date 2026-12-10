## plzip -- plzip, the multi-threaded compressor for the lzip format.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## the `plzip` command. Its output is ordinary lzip data, which lzip and
## other lzip-family tools decompress; it links the lzip compression library
## (`lzlib`).
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/plzip` builds
## it; without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package plzip:
  executable plzip:
    discard
