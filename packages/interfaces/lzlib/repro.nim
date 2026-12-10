## lzlib -- lzlib, the lzip compression library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## the C library `liblz` and its header `lzlib.h`: in-memory compression and
## decompression of the lzip format, with integrity checking of the
## decompressed data. plzip and the other lzip-family tools link it.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/lzlib` builds
## it; without that, a profile naming it is realized from the host or
## reported missing.

import repro_project_dsl

package lzlib:
  library libLz:
    discard
