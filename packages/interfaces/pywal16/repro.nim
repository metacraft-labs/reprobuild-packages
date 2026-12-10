## pywal16 -- pywal16, the 16-colour fork of pywal: `wal` generates a colour
## scheme from a wallpaper and applies it.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization of its own: `packages/source/pywal16` builds it
## from upstream's release, and otherwise a profile naming it is realized from
## the host (PATH) or reported missing. Upstream publishes no prebuilt
## binaries (pywal16 is pure Python). nixpkgs packages it as `pywal16`.

import repro_project_dsl

package pywal16:
  discard
