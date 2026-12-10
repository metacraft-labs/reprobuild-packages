## fblog -- a viewer that pretty-prints JSON log streams (brocode/fblog).
##
## ## Realizations
##
## * Nix: `nixpkgs#fblog` at the catalog's shared nixpkgs pin, which carries
##   4.16.0; the release binary below and the from-source realization
##   (`packages/source/fblog`, `fblogSource`) are 4.17.0.
## * Linux x86_64: the `fblog` executable attached to the v4.17.0 GitHub
##   release, a statically linked x86-64 build with no archive around it,
##   so the slice is `archiveType = "raw"`. Upstream's builds for other
##   platforms are not pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## Upstream publishes a SHA-512 digest (`fblog.sha512sum` on the same
## release) and no SHA-256 one. The SHA-256 below was computed over the
## download after checking it against that SHA-512 (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  FblogVersion = "4.17.0"

package fblog:
  provisioning:
    nixPackage "nixpkgs#fblog", executablePath = "bin/fblog",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/brocode/fblog/releases/download/v" &
        FblogVersion & "/fblog",
      sha256 = "2bc0a97ae4f03ec8169f6ce1319099ac4b6f9901247f62ffc61178a7347a59e4",
      archiveType = "raw",
      executablePath = "fblog",
      packageId = "fblog@" & FblogVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fblog@" & FblogVersion &
        ":linux-x86_64:sha256:2bc0a97ae4f03ec8169f6ce1319099ac4b6f9901247f62ffc61178a7347a59e4",
      version = FblogVersion
