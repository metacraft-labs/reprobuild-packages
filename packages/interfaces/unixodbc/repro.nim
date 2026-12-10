## unixodbc -- unixODBC, the ODBC driver manager for Unix.
##
## The canonical identity of the package: `libodbc.so.2`, `libodbcinst.so.2`
## and `libodbccr.so.2`, their headers and pkg-config files (`odbc.pc`,
## `odbcinst.pc`, `odbccr.pc`), and the `isql`, `iusql`, `odbcinst` and
## `odbc_config` tools. Applications and language bindings (pyodbc, the
## PostgreSQL and MariaDB ODBC drivers) link the driver manager and load the
## drivers named in `odbcinst.ini`.
##
## Realizations:
##
## * Source: `packages/source/unixodbc` builds the upstream release tarball.
## * Nix: nixpkgs' `unixODBC` attribute at the canonical pin; its `out`
##   output carries `bin/isql`.
##
## Upstream publishes no prebuilt binaries, so there is no archive arm.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package unixodbc:
  provisioning:
    nixPackage "nixpkgs#unixODBC", executablePath = "bin/isql",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
