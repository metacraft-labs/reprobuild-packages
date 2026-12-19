## tinysparql -- Lightweight RDF triplestore / SPARQL library (formerly
## tracker, exports `tinysparql-3.0` and `tracker-sparql-3.0`).

import repro_project_dsl

package tinysparql:
  versions:
    "3.8.2":
      sourceRepository = "https://gitlab.gnome.org/GNOME/tinysparql"

  library libtinysparql:
    kind shared

  executable tinysparql:
    discard
