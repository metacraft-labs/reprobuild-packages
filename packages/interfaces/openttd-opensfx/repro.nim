## openttd-opensfx -- OpenSFX, the free base sound set for OpenTTD
## (OpenTTD/OpenSFX).
##
## With OpenSFX (and OpenGFX for graphics) installed, OpenTTD is playable
## without the original Transport Tycoon Deluxe data files.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/openttd-opensfx`, which
## installs upstream's released set into OpenTTD's base-set directory. No
## archive arm: the set is platform-independent data, and upstream publishes
## no Linux x86_64 binary for it.

import repro_project_dsl

package `openttd-opensfx`:
  versions:
    "1.0.3":
      sourceRepository = "https://github.com/OpenTTD/OpenSFX"

  files baseset:
    ## `share/games/openttd/baseset/opensfx-1.0.3.tar`.
    discard
