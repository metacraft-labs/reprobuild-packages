## flac -- the Free Lossless Audio Codec: the `flac` and `metaflac` tools
## and the libFLAC / libFLAC++ libraries (xiph.org/flac).
##
## The canonical identity of the package. Realization: nixpkgs' `flac`, at
## the pinned nixpkgs; its default output (`bin`) holds the tools. No release
## archive is pinned: upstream publishes source tarballs and Windows builds
## only, no Linux binaries.
##
## The from-source realization is `packages/source/flac` (`flacSource`).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package flac:
  provisioning:
    nixPackage "nixpkgs#flac", executablePath = "bin/flac",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
