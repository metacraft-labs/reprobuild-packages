## tealdeer -- a fast client for the tldr pages, simplified community
## command examples (tealdeer-rs/tealdeer). Its command is `tldr`.
##
## Version 1.9.1, upstream's latest release (2026-10-24). Two realizations:
##
## * Nix: the `tealdeer` attribute of the catalog's shared nixpkgs pin.
## * Linux x86_64: upstream's static musl build, `tealdeer-linux-x86_64-musl`,
##   a bare executable with no archive around it, so the slice is
##   `archiveType = "raw"` and realize names the download `tldr`. Upstream
##   builds no glibc variant.
##
## Digest source: upstream's own `tealdeer-linux-x86_64-musl.sha256`
## published beside the asset; the SHA-256 computed over the downloaded
## binary (2026-12-10) matches it. The binary was run and reported
## `tealdeer 1.9.1`.
##
## The from-source recipe is `packages/source/tealdeer`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TealdeerVersion = "1.9.1"
  TealdeerBase = "https://github.com/tealdeer-rs/tealdeer/releases/download/v" &
    TealdeerVersion & "/tealdeer-"

package tealdeer:
  provisioning:
    nixPackage "nixpkgs#tealdeer", executablePath = "bin/tldr",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TealdeerBase & "linux-x86_64-musl",
      sha256 = "5a9c3f0691b9cf375ee5c99de802885f3d50498cf686a539e2ddda028eb6b4f6",
      archiveType = "raw",
      executablePath = "tldr",
      packageId = "tealdeer@" & TealdeerVersion,
      version = TealdeerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tealdeer@" & TealdeerVersion &
        ":linux-x86_64:sha256:5a9c3f0691b9cf375ee5c99de802885f3d50498cf686a539e2ddda028eb6b4f6"
