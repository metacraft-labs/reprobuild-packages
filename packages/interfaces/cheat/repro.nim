## cheat — creates and views interactive cheatsheets on the command line.
##
## The canonical identity of the package. It declares no realization other
## than the source recipe `packages/source/cheat`:
##
##   * The pinned nixpkgs carries 4.4.2, not the 5.1.0 the source recipe
##     builds, so there is no Nix arm.
##   * Upstream's Linux and macOS release assets are gzip-compressed bare
##     executables (`cheat-linux-amd64.gz`), which tarball provisioning
##     cannot unpack; only the Windows build comes as a zip.
##
## Cheatsheets are not part of the package: `cheat --init` writes a
## configuration, and the community sheets are fetched by the user.

import repro_project_dsl

package cheat:
  discard
