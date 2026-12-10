## mini_httpd -- ACME Labs' small HTTP server with CGI and HTTPS.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. mini_httpd
## serves files and runs CGI programs, with optional TLS through OpenSSL; it
## ships `htpasswd` for its basic-auth files. The name keeps upstream's
## underscore.
##
## Upstream publishes source tarballs only (acme.com), so this definition
## carries no archive realization. `packages/source/mini_httpd` builds it
## from source.
##
## There is no Nix route: nixpkgs's `mini-httpd` attribute is a different
## program (the GNU Savannah mini-httpd, a C++ server built on Boost), so no
## Nix contribution should map it to this interface.

import repro_project_dsl

package mini_httpd:
  discard
