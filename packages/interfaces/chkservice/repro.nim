## chkservice — an ncurses tool for managing systemd units from the terminal
## (originally https://github.com/linuxenko/chkservice, GPL-3.0-or-later).
##
## The canonical identity of the package. It has no Nix or archive
## realization: nixpkgs removed chkservice in 2024 after upstream deleted its
## repository, so the pinned nixpkgs does not carry it, and upstream never
## published binaries. The from-source recipe `packages/source/chkservice`
## realizes it.

import repro_project_dsl

package chkservice:
  executable chkservice:
    discard
