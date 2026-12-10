## vale — the syntax-aware prose linter (vale-cli/vale, formerly
## errata-ai/vale; the Go module is still `github.com/errata-ai/vale/v3`).
##
## Version 3.30.0, the latest stable release. The Linux x86_64 asset,
## `vale_3.30.0_Linux_64-bit.tar.gz`, holds `vale` at the archive root beside
## its README and LICENSE, so nothing is stripped. Styles are not part of the
## package: a project names them in its `.vale.ini` and `vale sync` fetches
## them.
##
## The SHA-256 below is upstream's, from `vale_3.30.0_checksums.txt` of the
## release, and matched the downloaded asset (2026-12-10). Not built in the
## cloud sandbox: this slice is a download, not a build.
##
## There is no `packages/source/vale` recipe yet. The Go recipes here fetch
## the upstream tag archive, and its digest could not be taken from the
## environment this interface was written in.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 3.13.0.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  ValeVersion = "3.30.0"
  ValeBase = "https://github.com/vale-cli/vale/releases/download/v" &
    ValeVersion & "/vale_" & ValeVersion & "_"

package vale:
  provisioning:
    nixPackage "nixpkgs#vale", executablePath = "bin/vale",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = ValeBase & "Linux_64-bit.tar.gz",
      sha256 = "7405d6da97dc2484650a96fefad003f844ff968def2d7a816e6953f001ab4819",
      archiveType = "tar.gz",
      executablePath = "vale",
      version = ValeVersion,
      packageId = "vale@" & ValeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:vale@" & ValeVersion &
        ":linux-x86_64:sha256:7405d6da97dc2484650a96fefad003f844ff968def2d7a816e6953f001ab4819"
