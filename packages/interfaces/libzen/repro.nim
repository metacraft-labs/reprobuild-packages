## libzen -- ZenLib, MediaArea's small C++ utility library.
##
## ZenLib supplies the string, file, thread and number helpers that
## MediaInfoLib (`libmediainfo`) and the MediaInfo tools are written
## against. It is a separate upstream project and a separate library
## (`libzen.so.0`, its `ZenLib/` headers and `libzen.pc`), so it is a
## separate package.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/libzen`. Upstream publishes no Linux
## binary archive of the library, so no release-archive realization is
## pinned.

import repro_project_dsl

package libzen:
  library libZen:
    ## `libzen.so.0`, the `ZenLib/` headers and `libzen.pc`.
    discard
