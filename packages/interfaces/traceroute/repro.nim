## traceroute -- the Linux traceroute, which prints the route packets take to
## a network host, probing with UDP by default and with ICMP or TCP on request.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/traceroute`
## builds it, and the nixpkgs attribute of the same name is `traceroute`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package traceroute:
  discard
