## darkhttpd -- a small, single-threaded static web server.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. darkhttpd is
## one C file that serves a directory over HTTP: `darkhttpd <dir> --port N`.
##
## Upstream publishes tags only (github.com/emikulic/darkhttpd), with no
## release binaries, so this definition carries no archive realization.
## `packages/source/darkhttpd` builds it from source. nixpkgs packages the
## same program as the attribute `darkhttpd`.

import repro_project_dsl

package darkhttpd:
  discard
