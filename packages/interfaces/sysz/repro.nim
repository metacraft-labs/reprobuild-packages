## sysz -- an fzf terminal UI for systemctl (joehillen/sysz).
##
## One bash script that lists system and user units in fzf, previews their
## status, and runs start, stop, restart, enable, journal and the other
## `systemctl` and `journalctl` actions on the units picked. It needs fzf
## 0.27.1 or later; `systemctl`, `journalctl` and `sudo` come from the
## system it manages.
##
## ## Realizations
##
## * Nix: nixpkgs' `sysz` (1.4.3 at the catalog's shared nixpkgs pin), which
##   puts fzf on the script's PATH.
## * From source: `packages/source/sysz` installs the same 1.4.3 script.
##
## Upstream publishes no compiled binaries. Its only release asset is the
## script itself, byte-identical to the one the source recipe fetches, so no
## archive realization is declared.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package sysz:
  provisioning:
    nixPackage "nixpkgs#sysz", executablePath = "bin/sysz",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

  executable sysz:
    discard
