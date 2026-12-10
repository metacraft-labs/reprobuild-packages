## resticprofile -- a configuration profile manager for restic
## (creativeprojects/resticprofile).
##
## resticprofile reads profiles (TOML, YAML, JSON or HCL) that name a restic
## repository, the paths to back up, retention and check settings and
## schedules, and runs `restic` with the matching flags; it can also install
## those schedules as systemd timers or crontab entries. It does not contain
## restic: the `restic` executable must be on `PATH` (or named in the
## profile) when it runs.
##
## ## Realizations
##
## * Nix: `nixpkgs#resticprofile` at the canonical nixpkgs revision, which
##   carries 0.31.0.
## * Linux x86_64: upstream's release archive for 0.35.0 built without the
##   `self-update` command, `resticprofile_no_self_update_0.35.0_linux_amd64.tar.gz`.
##   That is the build `packages/source/resticprofile` makes by default: a
##   program installed into the store must not replace its own executable.
##   The archive holds `resticprofile`, `LICENSE` and `README.md` at its
##   root, so nothing is stripped. The executable is static (built with
##   `CGO_ENABLED=0`). Its SHA-256 below is the one upstream publishes in the
##   release's `checksums.txt`, and it matches the archive downloaded from
##   the release (2026-12-10).
## * From source: `packages/source/resticprofile` builds the same 0.35.0.
##
## The arm declares its `version`, so a ranged `uses:` can select it.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  ResticprofileVersion = "0.35.0"
  ResticprofileBase =
    "https://github.com/creativeprojects/resticprofile/releases/download/v" &
    ResticprofileVersion & "/resticprofile_no_self_update_" &
    ResticprofileVersion

package resticprofile:
  provisioning:
    nixPackage "nixpkgs#resticprofile", executablePath = "bin/resticprofile",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = ResticprofileBase & "_linux_amd64.tar.gz",
      sha256 = "26d56039d33cd7ae3e8b7c56e5ef39a4b43d6848b36c7603261bf609ac34208e",
      archiveType = "tar.gz",
      executablePath = "resticprofile",
      packageId = "resticprofile@" & ResticprofileVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:resticprofile@" & ResticprofileVersion &
        ":linux-x86_64:sha256:26d56039d33cd7ae3e8b7c56e5ef39a4b43d6848b36c7603261bf609ac34208e",
      version = ResticprofileVersion
