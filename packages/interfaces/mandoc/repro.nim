## mandoc — the BSD mdoc/man formatter and manual toolkit.
##
## Upstream publishes source snapshots only, no binaries, so the one
## realization besides the source recipe `packages/source/mandoc` is the
## pinned nixpkgs package. That package carries 1.14.6, the same release the
## source recipe builds.
##
## The nixpkgs build also installs mandoc's `man`, `apropos`, `whatis` and
## `makewhatis` front ends. This identity names the formatter itself; the
## catalog's `man` command stays with `man-db`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package mandoc:
  provisioning:
    nixPackage "nixpkgs#mandoc", executablePath = "bin/mandoc",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
