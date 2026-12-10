## hwinfo -- hwinfo, openSUSE's hardware detection tool and its libhd
## library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no binaries; the source recipe `packages/source/hwinfo` builds
## the tool and the library. The nixpkgs attribute of the same program is
## `hwinfo`.

import repro_project_dsl

package hwinfo:
  discard
