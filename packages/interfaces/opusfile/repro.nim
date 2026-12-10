## opusfile -- the high-level library for decoding and seeking in Ogg Opus
## files (`libopusfile`, with `libopusurl` for HTTP streams).
##
## Realization: nixpkgs' `opusfile`, at the pinned nixpkgs. The anchor is the
## shared library in its `out` output. No release archive is pinned:
## upstream publishes source tarballs only.
##
## The from-source realization is `packages/source/opusfile`
## (`opusfileSource`).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package opusfile:
  provisioning:
    nixPackage "nixpkgs#opusfile", executablePath = "lib/libopusfile.so",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
