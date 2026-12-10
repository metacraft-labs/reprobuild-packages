## serd -- serd, the lightweight RDF (Turtle, NTriples, NQuads, TriG) C
## library and its `serdi` command-line tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/serd` builds
## it, and the nixpkgs attribute of the same name is `serd`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package serd:
  discard
