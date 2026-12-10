## MariaDB Connector/C built from its upstream source release.
##
## Connector/C is the C client library for MariaDB and MySQL servers:
## `libmariadb.so.3`, its headers, `libmariadb.pc`, the authentication,
## compression and I/O client plugins, and `mariadb_config`. Only the
## connector is built; a MariaDB server is a separate, much larger package.
##
## ## Source and digest
##
## Connector/C 3.4.12, the newest GA release (tag `v3.4.12`, posted on
## archive.mariadb.org on 2026-12-09). The SHA-256 is the one upstream
## publishes in `connector-c-3.4.12/sha256sums.txt` next to the tarball,
## and bytes downloaded from archive.mariadb.org hash to the same value.
##
## Verification: not built.
##
## ## Configuration
##
## Follows nixpkgs (`pkgs/servers/sql/mariadb/connector-c`) and Spack
## (`mariadb_c_client`):
##
## * TLS through OpenSSL (`WITH_SSL=OPENSSL`, the Unix default, stated so a
##   missing OpenSSL fails the build instead of silently dropping TLS).
## * The catalog's zlib instead of the bundled copy
##   (`WITH_EXTERNAL_ZLIB=ON`, as both do).
## * `libmysqlclient` compatibility links (`WITH_MYSQLCOMPAT=ON`, as both
##   do).
## * The server socket at `/run/mysqld/mysqld.sock`, nixpkgs' default.
## * The `zstd` compression plugin against the catalog's zstd and the
##   `remote_io` plugin against the catalog's curl, as nixpkgs links them.
##
## Deviations, and why:
##
## * The shared library installs to `lib`, not upstream's `lib/mariadb`, so
##   it sits where the catalog's library search paths look; the plugins
##   stay in `lib/mariadb/plugin`. `libmariadb.pc` and `mariadb_config`
##   report the same layout.
## * No GSSAPI plugin: the catalog has no Kerberos library yet.
## * No unit tests: they need a running server.
## * Warnings are not errors: upstream turns on `-Werror` unless the build
##   says otherwise, and newer compilers add warnings.
##
## `staticPlugins` (Spack's `static_plugins` variant, default off) builds the
## dialog, clear-password, caching-sha2 and sha256 authentication plugins
## into the library instead of loading them as modules. ed25519 stays a
## module, as in Spack.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MariadbConnectorCVersion* = "3.4.12"
  MariadbConnectorCSourceUrl* =
    "https://archive.mariadb.org/connector-c-" & MariadbConnectorCVersion &
      "/mariadb-connector-c-" & MariadbConnectorCVersion & "-src.tar.gz"
  MariadbConnectorCSourceHash* =
    "212f15c99175e4b167c765576bec69f893809099957f78fca29b4f1b921c09d7"
  MariadbConnectorCSourceRepository* =
    "https://github.com/mariadb-corporation/mariadb-connector-c"
  MariadbConnectorCCmakeOptions* = [
    "CMAKE_BUILD_TYPE=RelWithDebInfo",
    "INSTALL_LIBDIR=lib",
    "INSTALL_PLUGINDIR=lib/mariadb/plugin",
    "INSTALL_INCLUDEDIR=include/mariadb",
    "WITH_SSL=OPENSSL",
    "WITH_EXTERNAL_ZLIB=ON",
    "WITH_CURL=ON",
    "WITH_MYSQLCOMPAT=ON",
    "WITH_UNIT_TESTS=OFF",
    "CMAKE_COMPILE_WARNING_AS_ERROR=OFF",
    "MARIADB_UNIX_ADDR=/run/mysqld/mysqld.sock",
    "CLIENT_PLUGIN_ZSTD=DYNAMIC",
    "CLIENT_PLUGIN_REMOTE_IO=DYNAMIC",
    "CLIENT_PLUGIN_AUTH_GSSAPI_CLIENT=OFF",
  ]
  MariadbConnectorCStaticPluginOptions* = [
    "CLIENT_PLUGIN_DIALOG=STATIC",
    "CLIENT_PLUGIN_MYSQL_CLEAR_PASSWORD=STATIC",
    "CLIENT_PLUGIN_CACHING_SHA2_PASSWORD=STATIC",
    "CLIENT_PLUGIN_SHA256_PASSWORD=STATIC",
  ]
  MariadbConnectorCNativeBuildDeps* = [
    "cmake >=3.12",
    "ninja",
    "gcc >=11",
    "pkg-config",
  ]
  MariadbConnectorCBuildDeps* = [
    "openssl",
    "zlib",
    "zstd",
    "curl",
  ]

proc mariadbConnectorCCmakeOptions*(staticPlugins: bool): seq[string] =
  ## The CMake cache variables for one value of the `staticPlugins` option.
  result = @MariadbConnectorCCmakeOptions
  if staticPlugins:
    result.add(@MariadbConnectorCStaticPluginOptions)

package mariadbConnectorCSource:
  versions:
    "3.4.12":
      sourceRevision = "v" & MariadbConnectorCVersion
      sourceUrl = MariadbConnectorCSourceUrl
      sourceRepository = MariadbConnectorCSourceRepository

  fetch:
    url: MariadbConnectorCSourceUrl
    sha256: MariadbConnectorCSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.12"
    "ninja"
    "gcc >=11"
    ## OpenSSL, zstd and curl are found through pkg-config and CMake's
    ## find modules.
    "pkg-config"

  buildDeps:
    "openssl"
    "zlib"
    "zstd"
    "curl"

  config:
    ## Build the dialog, clear-password, caching-sha2 and sha256
    ## authentication plugins into `libmariadb` (Spack's `static_plugins`).
    staticPlugins: bool = false

  library libMariadb:
    ## `libmariadb.so.3`, its headers under `include/mariadb` and
    ## `libmariadb.pc`.
    discard

  executable mariadb_config:
    ## Prints the compile and link flags and the plugin directory.
    discard

  build:
    setCurrentOwningPackageOverride("mariadbConnectorCSource")
    try:
      let staticPlugins = readConfigurable[bool](
        "package.mariadbConnectorCSource.staticPlugins")
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = mariadbConnectorCCmakeOptions(staticPlugins))
      discard pkg.library("libMariadb")
      discard pkg.executable("mariadb_config")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl"
    "zlib"
    "zstd"
    "curl"
