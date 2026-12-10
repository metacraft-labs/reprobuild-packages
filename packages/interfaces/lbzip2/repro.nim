## lbzip2 -- lbzip2, the multi-threaded bzip2 compressor and decompressor.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## the three commands upstream's install puts on PATH: `lbzip2`, and the
## `lbunzip2` and `lbzcat` links that select decompression to a file and to
## standard output. Their output is ordinary bzip2 data.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/lbzip2` builds
## it; without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package lbzip2:
  executable lbzip2:
    discard

  executable lbunzip2:
    discard

  executable lbzcat:
    discard
