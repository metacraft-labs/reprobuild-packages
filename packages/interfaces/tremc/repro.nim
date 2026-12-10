## tremc -- tremc, a curses interface to the Transmission BitTorrent daemon.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization of its own: `packages/source/tremc` builds it from
## upstream's release, and otherwise a profile naming it is realized from the
## host (PATH) or reported missing. Upstream publishes no prebuilt binaries
## (tremc is a Python script). nixpkgs packages it as `tremc`.

import repro_project_dsl

package tremc:
  discard
