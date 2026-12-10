## terragrunt -- the orchestrator for Terraform and OpenTofu that runs many
## modules as one stack, keeps their backend and provider configuration DRY
## and wires one module's outputs into another's inputs
## (gruntwork-io/terragrunt).
##
## ## Realizations
##
## * Nix: `nixpkgs#terragrunt` at the catalog's shared nixpkgs pin, which
##   carries 0.93.12. It follows that pin, so it differs from the release
##   below by version, not by the command it provides.
## * Linux x86_64: upstream's release binary for 1.1.3,
##   `terragrunt_linux_amd64`
##   (https://github.com/gruntwork-io/terragrunt/releases/tag/v1.1.3), a bare
##   static executable. The arm is `archiveType = "raw"` and the realize step
##   renames the download to the declared `executablePath`, which is what
##   makes it callable as `terragrunt` despite the platform-suffixed file
##   name. Upstream's `.tar.gz` of the same build is not used: it holds the
##   same suffixed name without the executable bit.
##
## 1.1.3 is the release `packages/source/terragrunt` builds, so both
## realizations of this identity publish the same command at the same
## version. 1.1.4 and later require Go 1.27, which the catalog's `go` does
## not offer yet; the source recipe explains the pin. Upstream also
## publishes macOS, Windows and other Linux builds; only Linux x86_64 is
## pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below was computed over the binary downloaded from the GitHub
## release and matches the `SHA256SUMS` file upstream publishes beside it
## (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TerragruntVersion = "1.1.3"
  TerragruntBase =
    "https://github.com/gruntwork-io/terragrunt/releases/download/v" &
    TerragruntVersion & "/terragrunt_"

package terragrunt:
  provisioning:
    nixPackage "nixpkgs#terragrunt", executablePath = "bin/terragrunt",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TerragruntBase & "linux_amd64",
      sha256 = "d5da6a66741f4ee752aa3b502b57e47fd6d5c178942861b2507f14f083e7606e",
      archiveType = "raw",
      executablePath = "terragrunt",
      packageId = "terragrunt@" & TerragruntVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:terragrunt@" & TerragruntVersion &
        ":linux-x86_64:sha256:d5da6a66741f4ee752aa3b502b57e47fd6d5c178942861b2507f14f083e7606e",
      version = TerragruntVersion
