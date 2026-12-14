## nimlsp -- PMunch's Language Server Protocol server for Nim, which links
## nimsuggest in process.
##
## The canonical identity of the package, so that profiles and data files
## name it the same way everywhere. Upstream publishes no binaries (its
## releases are source tags only), so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH), or
## from source by ``packages/source/nimlsp``.

import repro_project_dsl

package nimlsp:
  discard
