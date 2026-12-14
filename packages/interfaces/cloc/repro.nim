## cloc — counts blank, comment and source lines in many programming
## languages (AlDanial/cloc).
##
## Upstream releases a Perl script (`cloc-<version>.pl`) and a Windows
## executable, no Linux binary. The only realization is the from-source
## recipe `packages/source/cloc`, which installs the released 2.12 script.
## A Nix arm is omitted until the pinned nixpkgs provides cloc 2.12 or
## later (it provides 2.06 at the catalog's canonical pin).

import repro_project_dsl

package cloc:
  discard
