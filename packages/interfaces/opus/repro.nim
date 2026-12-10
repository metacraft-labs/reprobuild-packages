## opus -- the Opus interactive speech and audio codec library, `libopus`
## (opus-codec.org, RFC 6716).
##
## The canonical identity follows upstream's pkg-config module (`opus.pc`)
## and Spack's name; nixpkgs calls the same library `libopus`. Realization:
## nixpkgs' `libopus`, at the pinned nixpkgs. The anchor is the shared
## library in its `out` output, so the resolver threads that `lib`
## directory onto the library path of a consumer. No release archive is
## pinned: upstream publishes source tarballs only.
##
## The from-source realization is `packages/source/opus` (`opusSource`).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package opus:
  provisioning:
    nixPackage "nixpkgs#libopus", executablePath = "lib/libopus.so",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
