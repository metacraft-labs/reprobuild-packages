## physfs -- PhysicsFS, the portable archive filesystem library
## (icculus/physfs).
##
## A game or application mounts directories and archives (ZIP, 7z, ISO9660,
## GRP, WAD, HOG, MVL, QPAK, SLB, VDF) into one read-only search path and
## writes only below a single configured write directory. Neverball is one
## of the many SDL games that link it.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/physfs`, which builds the
## shared library, its static archive, `physfs.h` and `physfs.pc`. No release
## archive is pinned: upstream publishes source releases only.

import repro_project_dsl

package physfs:
  versions:
    "3.2.0":
      sourceRepository = "https://github.com/icculus/physfs"

  library physfs:
    ## `libphysfs.so.1` and `libphysfs.a`, with `physfs.h` and `physfs.pc`.
    kind both
