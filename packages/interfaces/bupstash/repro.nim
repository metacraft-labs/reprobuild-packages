## bupstash -- bupstash, the encrypted, deduplicating backup tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux binary for its latest release (0.12.0; the last one
## was for 0.10.3), so this definition declares no archive realization:
## `packages/source/bupstash` builds it from the crate upstream published,
## and a profile naming it is otherwise realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package bupstash:
  discard
