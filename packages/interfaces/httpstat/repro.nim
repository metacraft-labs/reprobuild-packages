## httpstat -- shows where an HTTP request's time goes. It makes one request,
## prints the response's status line and headers, and draws a timing bar for
## each phase: DNS lookup, TCP connection, TLS handshake, server processing
## and content transfer (davecheney/httpstat, the Go implementation).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source recipe `packages/source/httpstat` builds version 1.3.0, the
## latest upstream release. This interface declares no other realization:
##
## * No Nix arm. Nixpkgs' `httpstat` attribute, like Homebrew's formula of
##   that name, is a different program: reorx/httpstat, a Python script that
##   runs curl. It has the same purpose and name but its own options and
##   output. No nixpkgs attribute packages this one, so that attribute must
##   not be mapped to this name.
## * No release archive. Upstream published binaries only for v1.0.0
##   (2016); later releases, 1.3.0 among them, publish none.

import repro_project_dsl

package httpstat:
  discard
