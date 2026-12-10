## sipcalc -- sipcalc, an IPv4 and IPv6 subnet calculator that also reads the
## addresses of local network interfaces.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/sipcalc`
## builds it, and the nixpkgs attribute of the same name is `sipcalc`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package sipcalc:
  discard
