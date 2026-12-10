## difftastic -- a structural diff that compares files by their syntax
## (Wilfred/difftastic). Its command is `difft`.
##
## Version 0.72.0, upstream's latest release (2026-10-29). Two realizations:
##
## * Nix: the `difftastic` attribute of the catalog's shared nixpkgs pin.
## * Linux x86_64: upstream's static `x86_64-unknown-linux-musl` build,
##   `difft-0.72.0-x86_64-unknown-linux-musl.tar.gz`, which holds `difft` at
##   its root, so nothing is stripped. Upstream also builds a glibc variant;
##   the static one is chosen because it runs on any Linux libc.
##
## Digest source: upstream publishes no checksum file for its release
## assets, so the SHA-256 below was computed over the archive downloaded
## from the release (2026-12-10). The extracted binary was run and reported
## `Difftastic 0.72.0`.
##
## The from-source recipe is `packages/source/difftastic`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DifftasticVersion = "0.72.0"
  DifftasticBase = "https://github.com/Wilfred/difftastic/releases/download/" &
    DifftasticVersion & "/difft-" & DifftasticVersion & "-"

package difftastic:
  provisioning:
    nixPackage "nixpkgs#difftastic", executablePath = "bin/difft",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DifftasticBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "27b9c1fe038a95682eed241265a3cacb781227730f106104b617e10067d38ff4",
      archiveType = "tar.gz",
      executablePath = "difft",
      packageId = "difftastic@" & DifftasticVersion,
      version = DifftasticVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:difftastic@" & DifftasticVersion &
        ":linux-x86_64:sha256:27b9c1fe038a95682eed241265a3cacb781227730f106104b617e10067d38ff4"
