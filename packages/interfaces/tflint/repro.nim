## tflint -- the pluggable linter for Terraform and OpenTofu configurations
## (terraform-linters/tflint). Its rulesets are separate plugins; the
## Terraform language ruleset is bundled in the executable.
##
## ## Licence
##
## Upstream licenses most of the tree under MPL-2.0, but some files of its
## `terraform` package are derived from Terraform 1.6 or later and are under
## BUSL-1.1 (`LICENSE-BUSL`, licensor IBM). Upstream states that the
## executables are therefore bound by both licenses.
##
## ## Realizations
##
## * Nix: `nixpkgs#tflint` at the catalog's shared nixpkgs pin, which carries
##   0.60.0. It follows that pin, so it differs from the release below by
##   version only, not by the command it provides.
## * Linux x86_64: upstream's release archive for 0.66.0,
##   `tflint_linux_amd64.zip`
##   (https://github.com/terraform-linters/tflint/releases/tag/v0.66.0). It
##   holds the static `tflint` executable alone, at its root, so nothing is
##   stripped.
##
## 0.66.0 is the release `packages/source/tflint` builds, so both
## realizations of this identity publish the same command at the same
## version. Upstream also publishes macOS, Windows and other Linux builds;
## only Linux x86_64 is pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below was computed over the archive downloaded from the GitHub
## release and matches the `checksums.txt` upstream publishes beside it
## (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TflintVersion = "0.66.0"
  TflintBase = "https://github.com/terraform-linters/tflint/releases/download/v" &
    TflintVersion & "/tflint_"

package tflint:
  provisioning:
    nixPackage "nixpkgs#tflint", executablePath = "bin/tflint",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TflintBase & "linux_amd64.zip",
      sha256 = "22be11cadc25cd02401e94c0ccc91aa63467debb8485c2a755d98f4c0a9d1e2e",
      archiveType = "zip",
      executablePath = "tflint",
      packageId = "tflint@" & TflintVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tflint@" & TflintVersion &
        ":linux-x86_64:sha256:22be11cadc25cd02401e94c0ccc91aa63467debb8485c2a755d98f4c0a9d1e2e",
      version = TflintVersion
