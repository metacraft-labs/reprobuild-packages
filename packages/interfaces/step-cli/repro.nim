## step-cli -- `step`, Smallstep's command-line tool for certificates, keys,
## JWTs, OAuth tokens and SSH certificate authorities (smallstep/cli).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The package
## is `step-cli`, after upstream's own package name and the nixpkgs
## attribute; the command it provides is `step`. The Nix contribution
## catalog (reprobuild-nix-packages) maps the nixpkgs attribute `step-cli`
## to this name.
##
## The one realization declared here is upstream's own Linux x86_64 release
## archive; on every other platform a profile naming it is realized from
## the host (PATH) or reported missing, or built from source by
## `packages/source/step-cli`, which pins the same version.
##
## Version 0.31.0. `step_linux_0.31.0_amd64.tar.gz` holds one top-level
## `step_0.31.0/` directory with the executable at `bin/step`. The SHA-256
## below is upstream's own, from `checksums.txt` in the same release, and
## matches the bytes downloaded on 2026-12-10.

import repro_project_dsl

const
  StepCliVersion = "0.31.0"
  StepCliBase = "https://github.com/smallstep/cli/releases/download/v" &
    StepCliVersion & "/step_"

package `step-cli`:
  provisioning:
    tarball url = StepCliBase & "linux_" & StepCliVersion & "_amd64.tar.gz",
      sha256 = "a7e13726efa8782f3d5459174dacf602ab3514b9431f2d42a6a75950b7685e5f",
      archiveType = "tar.gz",
      executablePath = "bin/step",
      extractPath = "step_" & StepCliVersion,
      packageId = "step-cli@" & StepCliVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:step-cli@" & StepCliVersion &
        ":linux-x86_64:sha256:a7e13726efa8782f3d5459174dacf602ab3514b9431f2d42a6a75950b7685e5f"
