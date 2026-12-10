## libopusenc -- the library for encoding Ogg Opus files and live streams.
##
## Realization: nixpkgs' `libopusenc`, at the pinned nixpkgs. The anchor is
## the shared library in its `out` output. No release archive is pinned:
## upstream publishes source tarballs only.
##
## The from-source realization is `packages/source/libopusenc`
## (`libopusencSource`).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package libopusenc:
  provisioning:
    nixPackage "nixpkgs#libopusenc", executablePath = "lib/libopusenc.so",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
