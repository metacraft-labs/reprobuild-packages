## ruff -- Astral's Python linter and formatter (astral-sh/ruff).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is
## realized from nixpkgs (`nixpkgs#ruff`, the canonical pin) and from source
## by `packages/source/ruff`, which builds 0.17.6.
##
## No release-archive slice yet: upstream publishes Linux, macOS and Windows
## archives on its GitHub releases, but none was pinned here, because no
## digest was taken from those bytes. A slice is added the way
## `packages/interfaces/prek` adds its own, with each digest computed over the
## downloaded archive and checked against upstream's `.sha256` files.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package ruff:
  provisioning:
    nixPackage "nixpkgs#ruff", executablePath = "bin/ruff",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
