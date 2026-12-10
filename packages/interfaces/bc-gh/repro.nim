## bc-gh -- Gavin Howard's implementation of the POSIX `bc` and `dc`
## arbitrary-precision calculators.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares the
## `bc-gh` and `dc-gh` commands: a `bc` and a `dc` that follow POSIX, add the
## GNU extensions and an extended maths library (`bc -l` loads it with the
## standard one), and are faster than GNU bc by upstream's benchmarks. The
## commands carry the `-gh` suffix so that they install beside GNU bc (the
## `bc` identity), whose `bc` and `dc` names they would otherwise take.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/bc-gh` builds it;
## without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package `bc-gh`:
  executable `bc-gh`:
    discard

  executable `dc-gh`:
    discard
