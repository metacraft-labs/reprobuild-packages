## ddcutil -- ddcutil, the DDC/CI and USB monitor-control tool and its
## libddcutil library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt binaries, so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH) or
## reported missing. `packages/source/ddcutil` builds it from source. Nixpkgs
## names it `ddcutil`.

import repro_project_dsl

package ddcutil:
  discard
