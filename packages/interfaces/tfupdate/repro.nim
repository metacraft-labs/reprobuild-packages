## tfupdate -- updates the version constraints of Terraform and OpenTofu,
## their providers and modules in `.tf` files, and refreshes
## `.terraform.lock.hcl` (minamijoyo/tfupdate).
##
## ## Realizations
##
## * Nix: `nixpkgs#tfupdate` at the catalog's shared nixpkgs pin, which
##   carries 0.9.3. It follows that pin, so it differs from the release below
##   by version only, not by the command it provides.
## * Linux x86_64: upstream's release archive for 0.10.3,
##   `tfupdate_0.10.3_linux_amd64.tar.gz`
##   (https://github.com/minamijoyo/tfupdate/releases/tag/v0.10.3). It holds
##   the static `tfupdate` executable at its root beside `CHANGELOG.md`,
##   `LICENSE` and `README.md`, so nothing is stripped.
##
## 0.10.3 is the release `packages/source/tfupdate` builds, so both
## realizations of this identity publish the same command at the same
## version. Upstream also publishes macOS, Windows and Linux arm64 builds;
## only Linux x86_64 is pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below was computed over the archive downloaded from the GitHub
## release and matches the `tfupdate_0.10.3_checksums.txt` file upstream
## publishes beside it (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TfupdateVersion = "0.10.3"
  TfupdateBase = "https://github.com/minamijoyo/tfupdate/releases/download/v" &
    TfupdateVersion & "/tfupdate_" & TfupdateVersion & "_"

package tfupdate:
  provisioning:
    nixPackage "nixpkgs#tfupdate", executablePath = "bin/tfupdate",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TfupdateBase & "linux_amd64.tar.gz",
      sha256 = "0165a5e9326f3c426766bfa6fba0f6630127b1fffa5e1a6a557b6457884f7396",
      archiveType = "tar.gz",
      executablePath = "tfupdate",
      packageId = "tfupdate@" & TfupdateVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tfupdate@" & TfupdateVersion &
        ":linux-x86_64:sha256:0165a5e9326f3c426766bfa6fba0f6630127b1fffa5e1a6a557b6457884f7396",
      version = TfupdateVersion
