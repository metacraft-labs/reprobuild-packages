## http-server -- http-server, a zero-configuration static HTTP server for
## the command line.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/http-server`
## builds it, and the nixpkgs attribute of the same name is `http-server`.
## Upstream publishes it only as an npm package of platform-neutral
## JavaScript, so no Linux binary archive is pinned.

import repro_project_dsl

package `http-server`:
  discard
