## hcledit -- reads and edits HCL files (Terraform, OpenTofu, Packer, ...)
## from scripts: get, set, append, remove and rename attributes and blocks
## without disturbing the surrounding formatting (minamijoyo/hcledit).
##
## ## Realizations
##
## * Nix: `nixpkgs#hcledit` at the catalog's shared nixpkgs pin, which
##   carries 0.2.17. It follows that pin, so it differs from the release
##   below by version only, not by the command it provides.
## * Linux x86_64: upstream's release archive for 0.2.19,
##   `hcledit_0.2.19_linux_amd64.tar.gz`
##   (https://github.com/minamijoyo/hcledit/releases/tag/v0.2.19). It holds
##   the static `hcledit` executable at its root beside `CHANGELOG.md`,
##   `LICENSE` and `README.md`, so nothing is stripped.
##
## 0.2.19 is the release `packages/source/hcledit` builds, so both
## realizations of this identity publish the same command at the same
## version. Upstream also publishes macOS, Windows and Linux arm64 builds;
## only Linux x86_64 is pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below was computed over the archive downloaded from the GitHub
## release and matches the `hcledit_0.2.19_checksums.txt` file upstream
## publishes beside it (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  HcleditVersion = "0.2.19"
  HcleditBase = "https://github.com/minamijoyo/hcledit/releases/download/v" &
    HcleditVersion & "/hcledit_" & HcleditVersion & "_"

package hcledit:
  provisioning:
    nixPackage "nixpkgs#hcledit", executablePath = "bin/hcledit",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = HcleditBase & "linux_amd64.tar.gz",
      sha256 = "f95214bae776e9b6bb1406189e438aaa592332e8bb10640099b6fee80b7930a2",
      archiveType = "tar.gz",
      executablePath = "hcledit",
      packageId = "hcledit@" & HcleditVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:hcledit@" & HcleditVersion &
        ":linux-x86_64:sha256:f95214bae776e9b6bb1406189e438aaa592332e8bb10640099b6fee80b7930a2",
      version = HcleditVersion
