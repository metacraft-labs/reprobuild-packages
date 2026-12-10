## rage -- rage, a Rust implementation of the age file encryption format
## (str4d/rage).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is a
## separate package from `age` (the Go reference implementation): the two
## read and write the same format, but provide different commands (`rage`
## and `rage-keygen`, against `age` and `age-keygen`). The Nix contribution
## catalog (reprobuild-nix-packages) maps the nixpkgs attribute `rage` to
## this name.
##
## The one realization declared here is upstream's own Linux x86_64 release
## archive; on every other platform a profile naming it is realized from
## the host (PATH) or reported missing, or built from source by
## `packages/source/rage`, which pins the same version.
##
## Version 0.13.0. `rage-v0.13.0-x86_64-linux.tar.gz` holds one top-level
## `rage/` directory with `rage`, `rage-keygen` and `rage-mount`; the slice
## exposes the first two (`rage-mount` needs FUSE on the host). The SHA-256
## below was computed over the asset downloaded on 2026-12-10; upstream
## publishes no checksum file beside it.

import repro_project_dsl

const
  RageVersion = "0.13.0"
  RageBase = "https://github.com/str4d/rage/releases/download/v" &
    RageVersion & "/rage-v" & RageVersion & "-"

package rage:
  provisioning:
    tarball url = RageBase & "x86_64-linux.tar.gz",
      sha256 = "b1b17f1be957953f92540527cbf1deca282a58cba780221d5762483580d4a7af",
      archiveType = "tar.gz",
      executablePath = "rage",
      extraExecutable = "rage-keygen",
      extractPath = "rage",
      packageId = "rage@" & RageVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rage@" & RageVersion &
        ":linux-x86_64:sha256:b1b17f1be957953f92540527cbf1deca282a58cba780221d5762483580d4a7af"
