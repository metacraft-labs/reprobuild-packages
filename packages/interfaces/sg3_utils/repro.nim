## sg3_utils -- sg3_utils, the utilities that send SCSI, SATA and NVMe commands
## to storage devices, and their libsgutils2 library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt binaries, so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH) or
## reported missing. `packages/source/sg3_utils` builds it from source. The
## name is upstream's, with its underscore, as Nixpkgs spells it too.

import repro_project_dsl

package `sg3_utils`:
  discard
