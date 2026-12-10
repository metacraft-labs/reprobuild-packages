## mariadb-connector-c -- MariaDB Connector/C, the client library for
## MariaDB and MySQL servers.
##
## The canonical identity of the package: `libmariadb.so.3` with its headers
## under `include/mariadb`, `libmariadb.pc`, the client plugins under
## `lib/mariadb/plugin`, and `mariadb_config`. Clients and language bindings
## (mysqlclient for Python, DBD::MariaDB, the MariaDB ODBC driver) link it to
## reach a MariaDB or MySQL server; the server itself is a separate package.
##
## Realizations:
##
## * Source: `packages/source/mariadb-connector-c` builds the upstream
##   source release.
## * Nix: nixpkgs' `mariadb-connector-c` attribute at the canonical pin. Its
##   `out` output carries the shared library under `lib/mariadb`.
##
## Upstream publishes no Linux binary archive of the connector, so there is
## no archive arm.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `mariadb-connector-c`:
  provisioning:
    nixPackage "nixpkgs#mariadb-connector-c",
      executablePath = "lib/mariadb/libmariadb.so",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
