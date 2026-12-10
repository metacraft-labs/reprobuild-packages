## ipcalc -- ipcalc, the IPv4 and IPv6 address and subnet calculator from
## gitlab.com/ipcalc (the C program Fedora ships, not the older Perl script
## of the same name).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/ipcalc`
## builds it, and the nixpkgs attribute of the same name is `ipcalc`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package ipcalc:
  discard
