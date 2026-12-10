## zola — the single-binary static site generator (getzola/zola): Markdown
## content and Tera templates to a site, with Sass, syntax highlighting and a
## search index built in.
##
## Version 0.23.6, the latest stable release, and the one
## `packages/source/zola` builds. The Nix realization follows the catalog's
## shared nixpkgs pin, which carries 0.21.0.
##
## The Linux x86_64 asset is upstream's `x86_64-unknown-linux-gnu` build, a
## `tar.gz` with `zola` at its root beside an `artifacts/` directory of man
## pages, so nothing is stripped. It links the host's glibc dynamically.
## Upstream publishes no checksum file for its release assets, so the SHA-256
## below was computed over the downloaded asset (2026-12-10). Not built in
## the cloud sandbox: this slice is a download, not a build.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  ZolaVersion = "0.23.6"
  ZolaBase = "https://github.com/getzola/zola/releases/download/v" &
    ZolaVersion & "/zola-v" & ZolaVersion & "-"

package zola:
  provisioning:
    nixPackage "nixpkgs#zola", executablePath = "bin/zola",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = ZolaBase & "x86_64-unknown-linux-gnu.tar.gz",
      sha256 = "8f5132b3522412d04e395e0b25f6d68613ad272a873e54a2b3ebf664873024a4",
      archiveType = "tar.gz",
      executablePath = "zola",
      version = ZolaVersion,
      packageId = "zola@" & ZolaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:zola@" & ZolaVersion &
        ":linux-x86_64:sha256:8f5132b3522412d04e395e0b25f6d68613ad272a873e54a2b3ebf664873024a4"
