## autorestic -- a configuration-file front end for restic
## (cupcakearmy/autorestic).
##
## autorestic reads `.autorestic.yml`, which names restic repositories
## ("backends") and the directories to back up into them ("locations"), and
## runs `restic` for each pair: backups, restores, `forget` policies and cron
## schedules. It does not contain restic. The `restic` executable must be on
## `PATH` when autorestic runs; nixpkgs packages it the same way, as a
## separate program.
##
## ## Realizations
##
## * Nix: `nixpkgs#autorestic` at the canonical nixpkgs revision, which
##   carries 1.8.3.
## * From source: `packages/source/autorestic` builds 1.8.3 with the catalog's
##   `go`.
##
## There is no release-archive arm. Upstream's Linux x86_64 release asset,
## `autorestic_1.8.3_linux_amd64.bz2`, is a bare bzip2-compressed executable,
## not an archive, and no `archiveType` unpacks that shape. Upstream does
## publish `SHA256SUMS` beside it, so an arm can follow once one does.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package autorestic:
  provisioning:
    nixPackage "nixpkgs#autorestic", executablePath = "bin/autorestic",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
