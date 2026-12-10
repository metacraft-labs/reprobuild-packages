## pyfiglet -- pyfiglet, FIGlet in pure Python: renders text as ASCII-art
## banners, as a library and as the `pyfiglet` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization of its own: `packages/source/pyfiglet` builds it
## from upstream's release, and otherwise a profile naming it is realized from
## the host (PATH) or reported missing. Upstream publishes no prebuilt
## binaries (pyfiglet is pure Python). nixpkgs packages it as
## `python3Packages.pyfiglet`.

import repro_project_dsl

package pyfiglet:
  discard
