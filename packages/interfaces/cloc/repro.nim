## cloc — counts blank, comment and source lines in many programming
## languages (AlDanial/cloc).
##
## Upstream releases a Perl script (`cloc-<version>.pl`) and a Windows
## executable, no Linux binary, so the package is provisioned from the
## pinned nixpkgs; the from-source recipe `packages/source/cloc` installs the
## released script itself.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package cloc:
  provisioning:
    nixPackage "nixpkgs#cloc", executablePath = "bin/cloc",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
