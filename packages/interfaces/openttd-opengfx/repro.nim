## openttd-opengfx -- OpenGFX, the free base graphics set for OpenTTD
## (OpenTTD/OpenGFX).
##
## With OpenGFX (and OpenSFX for sounds) installed, OpenTTD is playable
## without the original Transport Tycoon Deluxe data files.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/openttd-opengfx`, which
## installs upstream's released set into OpenTTD's base-set directory. No
## archive arm: the set is platform-independent data, and upstream publishes
## no Linux x86_64 binary for it.

import repro_project_dsl

package `openttd-opengfx`:
  versions:
    "8.0":
      sourceRepository = "https://github.com/OpenTTD/OpenGFX"

  files baseset:
    ## `share/games/openttd/baseset/opengfx-8.0.tar`.
    discard
