## perf -- perf, the Linux profiler built from the kernel's tools/perf.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 binary archives, so this definition declares no
## archive realization; `packages/source/perf` builds it from source.

import repro_project_dsl

package perf:
  discard
