## iamb -- a Matrix chat client for the terminal with vim keybindings
## (ulyssa/iamb, https://iamb.chat).
##
## ## Realizations
##
## * Nix: the `iamb` attribute of the catalog's pinned nixpkgs. That
##   revision carries 0.0.10; the release archive below and
##   `packages/source/iamb` provide 0.13.1, so the Nix arm declares no
##   version and the two meet when the pin moves.
## * Linux x86_64 release archive: upstream's
##   `iamb-0.13.1-x86_64-unknown-linux-musl.tar.gz` from the 0.13.1 GitHub
##   release, a static musl build. It holds `iamb` beside `LICENSE`, the
##   manual pages, the sample configurations and the themes, all under
##   `iamb-0.13.1/`, which `stripComponents = 1` removes. Upstream also
##   publishes aarch64 Linux, macOS and Windows archives, which are not
##   pinned here.
## * From source: `packages/source/iamb`.
##
## The archive's SHA-256 was computed over the asset downloaded from the
## GitHub release (2026-12-10). Upstream publishes no checksum file.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  IambVersion = "0.13.1"
  IambBase = "https://github.com/ulyssa/iamb/releases/download/v" &
    IambVersion & "/iamb-" & IambVersion & "-"

package iamb:
  provisioning:
    nixPackage "nixpkgs#iamb", executablePath = "bin/iamb",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = IambBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "c612e8c5405f1c52fccc845b8c609936bbc5736be7fa2c20bf94185ed88a673a",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "iamb",
      packageId = "iamb@" & IambVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:iamb@" & IambVersion &
        ":linux-x86_64:sha256:c612e8c5405f1c52fccc845b8c609936bbc5736be7fa2c20bf94185ed88a673a",
      version = IambVersion
