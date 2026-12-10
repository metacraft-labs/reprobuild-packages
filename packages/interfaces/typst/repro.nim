## typst — the markup-based typesetter (typst/typst): `typst compile` turns a
## `.typ` document into a PDF, with no TeX installation behind it.
##
## Version 0.15.1, the latest stable release, and the one
## `packages/source/typst` builds from the `typst-cli` crate. The Nix
## realization follows the catalog's shared nixpkgs pin, which carries
## 0.14.1. Typst Universe packages (`@preview/...`) are downloaded by the
## program at run time, into the user's cache; nothing here pins them.
##
## The Linux x86_64 asset is upstream's static `-unknown-linux-musl` build,
## a `tar.xz` that wraps `typst` (beside its README, NOTICE and LICENSE) in a
## `typst-x86_64-unknown-linux-musl/` directory, hence one component of
## strip. Upstream publishes no checksum file for its release assets, so the
## SHA-256 below was computed over the downloaded asset (2026-12-10). Not
## built in the cloud sandbox: this slice is a download, not a build.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TypstVersion = "0.15.1"
  TypstBase = "https://github.com/typst/typst/releases/download/v" &
    TypstVersion & "/typst-"

package typst:
  provisioning:
    nixPackage "nixpkgs#typst", executablePath = "bin/typst",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TypstBase & "x86_64-unknown-linux-musl.tar.xz",
      sha256 = "a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c",
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "typst",
      version = TypstVersion,
      packageId = "typst@" & TypstVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:typst@" & TypstVersion &
        ":linux-x86_64:sha256:a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c"
