## watchexec -- runs a command whenever files change
## (watchexec/watchexec, the `watchexec-cli` crate).
##
## Realized from Nix (the `watchexec` attribute of the catalog's shared
## nixpkgs pin) and from source (`packages/source/watchexec`, version
## 2.9.0).
##
## There is no release-archive realization yet. Upstream's latest release,
## 2.9.0 (2026-12-09), is published on crates.io, but its GitHub release
## carried no binaries when this was written (2026-12-10); an archive arm for
## an older release would offer a different version than the source recipe.
## Add the `x86_64-unknown-linux-musl` tarball, with upstream's published
## `.sha256`, once the 2.9.0 assets exist.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package watchexec:
  provisioning:
    nixPackage "nixpkgs#watchexec", executablePath = "bin/watchexec",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
