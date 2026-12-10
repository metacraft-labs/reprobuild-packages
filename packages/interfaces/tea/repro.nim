## tea -- the command-line client for Gitea and Forgejo (gitea.com/gitea/tea):
## repositories, issues, pull requests, releases and logins of a Gitea or
## Forgejo server from the terminal.
##
## ## Realizations
##
## * Nix: `nixpkgs#tea` at the canonical nixpkgs revision, which carries
##   0.11.1 -- an older release than the archive arms below. A `uses:` that
##   names a range above 0.11 selects an archive arm or the source recipe.
## * Release binaries for 0.16.0, from upstream's download server
##   (https://dl.gitea.com/tea/0.16.0/). Upstream publishes each target as a
##   bare executable (and an `.xz` of it); the bare form is pinned, so every
##   slice is `archiveType = "raw"` and the realize step renames the download
##   to the declared `executablePath`. The Linux builds are static Go
##   programs. Only Linux x86_64 and aarch64 are pinned here.
## * From source: `packages/source/tea` builds the same 0.16.0.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only. The Nix arm has none, like every
## `nixPackage` arm in this catalog: it realizes whatever the pinned nixpkgs
## carries.
##
## Each SHA-256 below is upstream's published checksum for the file
## (`checksums.txt` and the per-file `.sha256` beside it), and matches the
## digest computed over the downloaded file (2026-12-10). The x86_64 binary
## was run once and reported `Version: 0.16.0`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TeaVersion = "0.16.0"
  TeaBase = "https://dl.gitea.com/tea/" & TeaVersion & "/tea-" &
    TeaVersion & "-"

package tea:
  provisioning:
    nixPackage "nixpkgs#tea", executablePath = "bin/tea",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TeaBase & "linux-amd64",
      sha256 = "9c142c8a0b31485eea2387031c1c404f12b7141075eb4ffbd7ced49441590636",
      archiveType = "raw",
      executablePath = "tea",
      packageId = "tea@" & TeaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tea@" & TeaVersion &
        ":linux-x86_64:sha256:9c142c8a0b31485eea2387031c1c404f12b7141075eb4ffbd7ced49441590636",
      version = TeaVersion

    tarball url = TeaBase & "linux-arm64",
      sha256 = "0e14a036322eeb1fc55e266acafeb8490e523ed99f9232034ae74861e2339879",
      archiveType = "raw",
      executablePath = "tea",
      packageId = "tea@" & TeaVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:tea@" & TeaVersion &
        ":linux-aarch64:sha256:0e14a036322eeb1fc55e266acafeb8490e523ed99f9232034ae74861e2339879",
      version = TeaVersion
