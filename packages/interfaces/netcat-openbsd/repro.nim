## netcat-openbsd -- OpenBSD's `nc`, as Debian ports it to Linux: TCP, UDP and
## Unix-domain sockets for listening, connecting and port scanning. It is the
## `nc` most scripts assume.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under
## `packages/source/netcat-openbsd` builds it, and the nixpkgs attribute of
## the same name is `netcat-openbsd`. Neither OpenBSD nor Debian publishes a
## Linux binary archive, so none is pinned.

import repro_project_dsl

package `netcat-openbsd`:
  discard
