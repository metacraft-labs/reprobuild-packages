## zopfli -- Zopfli, Google's high-ratio deflate / zlib / gzip compressor:
## the `zopfli` and `zopflipng` commands and the `libzopfli` and
## `libzopflipng` libraries.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes tags only, no binaries, so this definition declares no archive
## realization; `packages/source/zopfli` builds it from source. The Nix
## contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `zopfli` to this name.

import repro_project_dsl

package zopfli:
  discard
