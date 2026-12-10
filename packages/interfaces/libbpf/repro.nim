## libbpf -- libbpf, the library that loads and manages Linux eBPF programs and maps.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 binary archives, so this definition declares no
## archive realization; `packages/source/libbpf` builds it from source.

import repro_project_dsl

package libbpf:
  discard
