## rhash -- RHash, the command and library (`librhash`) that compute and
## verify checksums and magnet links in many formats: CRC32, MD5, the SHA-1,
## SHA-2 and SHA-3 families, BLAKE2, BLAKE3, BitTorrent BTIH, ED2K, TTH,
## GOST and others (github.com/rhash/RHash).
##
## The canonical identity of the package, so that profiles and data files
## name it the same way everywhere. Upstream's binary releases are for
## Windows only, so no release archive is pinned; the from-source recipe
## `packages/source/rhash` builds the version named here.

import repro_project_dsl

package rhash:
  versions:
    "1.4.6":
      sourceRepository = "https://github.com/rhash/RHash"

  executable rhash:
    discard

  library librhash:
    discard
