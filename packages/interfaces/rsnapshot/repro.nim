## rsnapshot -- filesystem snapshots with rsync and hard links
## (rsnapshot/rsnapshot).
##
## rsnapshot keeps rotating snapshots (`alpha.0`, `alpha.1`, ...) of local
## or remote directories: each run copies the newest snapshot as hard links
## and lets rsync update only what changed, so every snapshot looks complete
## while unchanged files take no extra space. It is a Perl program that runs
## `rsync`, and `ssh` for remote sources.
##
## ## Realizations
##
## * Nix: `nixpkgs#rsnapshot` at the canonical nixpkgs revision, which
##   carries 1.5.1.
## * From source: `packages/source/rsnapshot` builds 1.5.1 against the
##   catalog's `perl` and `rsync`.
##
## There is no release-archive arm: upstream publishes source tarballs only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package rsnapshot:
  provisioning:
    nixPackage "nixpkgs#rsnapshot", executablePath = "bin/rsnapshot",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
