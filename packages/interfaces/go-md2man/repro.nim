## go-md2man — converts Markdown to roff man pages.
##
## Upstream publishes no binaries, so the one realization besides the source
## recipe `packages/source/go-md2man` is the pinned nixpkgs package. That
## package carries 2.0.7, the same release the source recipe builds.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `go-md2man`:
  provisioning:
    nixPackage "nixpkgs#go-md2man", executablePath = "bin/go-md2man",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
