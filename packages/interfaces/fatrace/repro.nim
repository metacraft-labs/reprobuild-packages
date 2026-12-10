## fatrace -- reports file access events from every process on the system.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. fatrace
## (https://github.com/martinpitt/fatrace) uses the kernel's fanotify
## interface, so it runs with CAP_SYS_ADMIN; `power-usage-report` is its
## Python helper that runs it beside `powertop`.
##
## `packages/source/fatrace` builds it from source. Upstream publishes no
## binaries, so this definition declares no archive realization.

import repro_project_dsl

package fatrace:
  executable fatrace:
    discard

  executable `power-usage-report`:
    discard
