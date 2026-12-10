## help2man -- GNU help2man, which writes a man page from a program's
## `--help` and `--version` output.
##
## GNU packages (coreutils, sed, grep, tar, libtool, ...) call it at build
## time when their shipped man pages are older than the programs they
## describe, and many smaller projects use it to produce their only
## manual.
##
## Realization: nixpkgs' `help2man`, at the pinned nixpkgs, anchored on
## the executable, and the from-source recipe under
## `packages/source/help2man`. No release archive is pinned: upstream
## publishes source tarballs only, no Linux binaries.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package help2man:
  provisioning:
    nixPackage "nixpkgs#help2man", executablePath = "bin/help2man",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
