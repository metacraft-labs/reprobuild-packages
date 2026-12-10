## sdparm -- sdparm, the SCSI disk parameter utility.
##
## Lists and changes the mode pages, VPD pages and commands of SCSI devices,
## and of SATA disks behind a SCSI-to-ATA translation layer. The canonical
## identity of the package, so that profiles, data files and provisioning
## contributions name it the same way everywhere. This module declares no
## archive realization: upstream publishes source tarballs and distribution
## packages, not a plain Linux x86_64 archive. The source recipe
## `packages/source/sdparm` builds it. The nixpkgs attribute of the same
## program is `sdparm`.

import repro_project_dsl

package sdparm:
  discard
