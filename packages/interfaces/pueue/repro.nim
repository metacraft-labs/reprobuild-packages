## pueue -- a queue for long-running shell commands (Nukesor/pueue). The
## `pueued` daemon runs the queued commands sequentially or in parallel
## groups, and the `pueue` client adds, inspects, pauses and reorders them
## from any terminal; the queue survives the terminal that filled it.
##
## ## Realizations
##
## * Nix: `nixpkgs#pueue` at the catalog's canonical nixpkgs pin, which
##   carries both commands.
## * From source: `packages/source/pueue` builds 4.0.5 and installs both
##   commands.
##
## There is no archive arm. Upstream does publish static Linux x86_64 builds,
## but as two bare executables (`pueue-x86_64-unknown-linux-musl` and
## `pueued-x86_64-unknown-linux-musl`), and a `tarball` arm realizes one
## file. An arm for the client alone would give a `pueue` with no daemon to
## talk to.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package pueue:
  provisioning:
    nixPackage "nixpkgs#pueue", executablePath = "bin/pueue",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
