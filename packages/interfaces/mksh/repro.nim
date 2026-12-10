## mksh -- mksh, the MirBSD Korn shell, a POSIX shell with ksh extensions; the
## system shell of Android.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt Linux binaries, so this definition declares no
## archive realization; the from-source recipe `packages/source/mksh` builds
## it, and the Nix contribution catalog (reprobuild-nix-packages) can map
## the nixpkgs attribute `mksh` to this name.

import repro_project_dsl

package mksh:
  discard
