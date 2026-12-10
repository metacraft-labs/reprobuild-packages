## lighttpd -- the lighttpd web server.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. lighttpd
## serves static files and hands dynamic requests to FastCGI, SCGI, CGI and
## proxy back ends; one `lighttpd.conf` drives it.
##
## Upstream publishes source releases only (download.lighttpd.net), so this
## definition carries no archive realization. `packages/source/lighttpd`
## builds it from source. nixpkgs packages the same program as the
## attribute `lighttpd`.

import repro_project_dsl

package lighttpd:
  discard
