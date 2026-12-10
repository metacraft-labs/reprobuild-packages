## libjodycode -- the shared code library behind jdupes
## (codeberg.org/jbruchon/libjodycode): Unicode-aware file and path
## wrappers, the jody_hash hash, and the clone and link primitives jdupes
## deduplicates files with.
##
## The canonical identity of the package, so that recipes and profiles name
## it the same way everywhere. Upstream publishes source tags only, so no
## release archive is pinned; the from-source recipe
## `packages/source/libjodycode` builds the version named here.

import repro_project_dsl

package libjodycode:
  versions:
    "4.3.1":
      sourceRepository = "https://codeberg.org/jbruchon/libjodycode"

  library libjodycode:
    discard
