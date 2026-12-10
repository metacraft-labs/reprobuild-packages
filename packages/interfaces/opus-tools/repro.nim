## opus-tools -- the Opus command-line tools `opusenc`, `opusdec` and
## `opusinfo`.
##
## Realization: nixpkgs' `opus-tools`, at the pinned nixpkgs. No release
## archive is pinned: upstream publishes source tarballs only.
##
## The from-source realization is `packages/source/opus-tools`
## (`opusToolsSource`).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `opus-tools`:
  provisioning:
    nixPackage "nixpkgs#opus-tools", executablePath = "bin/opusenc",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
