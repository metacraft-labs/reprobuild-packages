## pbzip2 -- pbzip2, the parallel implementation of the bzip2 compressor.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## the three commands upstream's install puts on PATH: `pbzip2`, and the
## `pbunzip2` and `pbzcat` links that select decompression to a file and to
## standard output. Their output is ordinary bzip2 data, and pbzip2 links
## the bzip2 library (`libbz2`).
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/pbzip2` builds
## it; without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package pbzip2:
  executable pbzip2:
    discard

  executable pbunzip2:
    discard

  executable pbzcat:
    discard
