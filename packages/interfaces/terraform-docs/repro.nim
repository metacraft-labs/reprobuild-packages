## terraform-docs -- generates documentation (Markdown, AsciiDoc, JSON, YAML,
## tfvars, ...) from the inputs, outputs, providers and resources of a
## Terraform or OpenTofu module.
##
## ## Realizations
##
## * Nix: `nixpkgs#terraform-docs` at the catalog's shared nixpkgs pin, which
##   carries 0.20.0. It follows that pin, so it differs from the release
##   below by version only, not by the command it provides.
## * Linux x86_64: upstream's release archive for 0.24.0,
##   `terraform-docs-v0.24.0-linux-amd64.tar.gz`
##   (https://github.com/terraform-docs/terraform-docs/releases/tag/v0.24.0).
##   It holds the static `terraform-docs` executable at its root beside
##   `LICENSE` and `README.md`, so nothing is stripped.
##
## 0.24.0 is the release `packages/source/terraform-docs` builds, so both
## realizations of this identity publish the same command at the same
## version. 0.25.x is newer, but its `go.mod` requires Go 1.27, which the
## catalog's `go` does not offer yet; the source recipe explains the pin.
## Upstream also publishes macOS, Windows, FreeBSD and other Linux builds;
## only Linux x86_64 is pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below was computed over the archive downloaded from the GitHub
## release and matches the `terraform-docs-v0.24.0.sha256sum` file upstream
## publishes beside it (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TerraformDocsVersion = "0.24.0"
  TerraformDocsBase =
    "https://github.com/terraform-docs/terraform-docs/releases/download/v" &
    TerraformDocsVersion & "/terraform-docs-v" & TerraformDocsVersion & "-"

package `terraform-docs`:
  provisioning:
    nixPackage "nixpkgs#terraform-docs", executablePath = "bin/terraform-docs",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TerraformDocsBase & "linux-amd64.tar.gz",
      sha256 = "9005daf969de0b50134493a2c00078b49f5f5b39d021cda7c89bf4d4f3d776d3",
      archiveType = "tar.gz",
      executablePath = "terraform-docs",
      packageId = "terraform-docs@" & TerraformDocsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:terraform-docs@" & TerraformDocsVersion &
        ":linux-x86_64:sha256:9005daf969de0b50134493a2c00078b49f5f5b39d021cda7c89bf4d4f3d776d3",
      version = TerraformDocsVersion
