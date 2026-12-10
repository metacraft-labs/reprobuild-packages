## PostgreSQL built from its upstream source release with meson.
##
## The server (`postgres`, `initdb`, `pg_ctl`), the client tools (`psql`,
## `pg_dump`, `pg_restore`, `pg_basebackup`, ...), the client library
## `libpq` with its headers and `libpq.pc`, `pg_config`, and the contrib
## extensions. Service units, data directories and users belong to the
## system configuration that runs the server, not to this recipe.
##
## ## Source and digest
##
## PostgreSQL 19.0, the newest final release on ftp.postgresql.org. The
## SHA-256 is the one upstream publishes in
## `postgresql-19.0.tar.bz2.sha256` next to the tarball, and bytes
## downloaded from ftp.postgresql.org hash to the same value.
##
## Verification: not built.
##
## ## Configuration
##
## Every meson feature is set explicitly, so the build never picks up a
## library merely because the build host has it. Nixpkgs
## (`pkgs/servers/sql/postgresql`) and Spack (`postgresql`) both build with
## autoconf; this recipe uses upstream's meson build with the same feature
## set where the catalog has the library:
##
## * always on: OpenSSL, readline, zlib, zstd (nixpkgs links all four;
##   Spack always links OpenSSL and readline);
## * `icu` (default on, as in nixpkgs' `icuSupport` and Spack's `+icu`);
## * `libxml` (default on, as nixpkgs always builds it; Spack's `+xml`);
## * `plperl` and `plpython` (default off, as Spack's `perl` and `python`
##   variants; nixpkgs builds them into separate outputs).
##
## Off, because the catalog has no recipe for the library yet: lz4 (nixpkgs
## links it), GSSAPI, LDAP, Tcl, liburing, libnuma, SELinux and libuuid.
## Also off: systemd notification (it belongs with the service unit), libcurl
## OAuth, PAM, NLS, JIT (needs LLVM; nixpkgs ships it as a separate
## variant), the documentation (needs xsltproc and the DocBook
## stylesheets) and the TAP tests. The time-zone database is upstream's
## own, compiled during the build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PostgresqlVersion* = "19.0"
  PostgresqlSourceUrl* =
    "https://ftp.postgresql.org/pub/source/v" & PostgresqlVersion &
      "/postgresql-" & PostgresqlVersion & ".tar.bz2"
  PostgresqlSourceHash* =
    "a89fd70efbad6a08c7dbed8d4872e3af30170d9e5ca9dc7906523be95b4e692d"
  PostgresqlSourceRepository* = "https://git.postgresql.org/git/postgresql.git"
  PostgresqlMesonOptions* = [
    "ssl=openssl",
    "readline=enabled",
    "libedit_preferred=false",
    "zlib=enabled",
    "zstd=enabled",
    "lz4=disabled",
    "libxslt=disabled",
    "uuid=none",
    "gssapi=disabled",
    "ldap=disabled",
    "pam=disabled",
    "bsd_auth=disabled",
    "bonjour=disabled",
    "selinux=disabled",
    "systemd=disabled",
    "pltcl=disabled",
    "nls=disabled",
    "llvm=disabled",
    "dtrace=disabled",
    "liburing=disabled",
    "libnuma=disabled",
    "libcurl=disabled",
    "docs=disabled",
    "docs_pdf=disabled",
    "tap_tests=disabled",
  ]
  PostgresqlNativeBuildDeps* = [
    "meson >=0.57.2",
    "ninja",
    "gcc >=11",
    "pkg-config",
    "flex",
    "bison >=2.3",
    "perl >=5.14",
    "python3",
  ]
  PostgresqlBuildDeps* = [
    "openssl >=1.1.1",
    "readline",
    "zlib",
    "zstd >=1.4.0",
    "icu",
    "libxml2 >=2.6.23",
  ]
  PostgresqlExecutables* = [
    "postgres", "initdb", "pg_ctl", "psql", "pg_dump", "pg_dumpall",
    "pg_restore", "pg_basebackup", "pg_isready", "pg_config",
  ]

proc feature(enabled: bool): string =
  if enabled: "enabled" else: "disabled"

proc postgresqlMesonOptions*(icu, libxml, plperl, plpython: bool):
    seq[string] =
  ## The meson options for one choice of the recipe's feature switches.
  result = @PostgresqlMesonOptions
  result.add("icu=" & feature(icu))
  result.add("libxml=" & feature(libxml))
  result.add("plperl=" & feature(plperl))
  result.add("plpython=" & feature(plpython))

package postgresqlSource:
  versions:
    "19.0":
      sourceRevision = "REL_19_0"
      sourceUrl = PostgresqlSourceUrl
      sourceRepository = PostgresqlSourceRepository

  fetch:
    url: PostgresqlSourceUrl
    sha256: PostgresqlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.57.2"
    "ninja"
    "gcc >=11"
    "pkg-config"
    ## The release tarball carries no generated parsers or scanners.
    "flex"
    "bison >=2.3"
    ## Perl generates catalog and node headers; Python runs the flex
    ## wrapper. With `plperl` / `plpython` on, the same interpreters
    ## provide the embedded libraries.
    "perl >=5.14"
    "python3"

  buildDeps:
    "openssl >=1.1.1"
    "readline"
    "zlib"
    "zstd >=1.4.0"
    "icu"
    "libxml2 >=2.6.23"

  config:
    ## ICU collations (nixpkgs `icuSupport`, Spack `+icu`).
    icu: bool = true
    ## The `xml` type and SQL/XML functions (Spack `+xml`).
    libxml: bool = true
    ## The PL/Perl procedural language (Spack `+perl`).
    plperl: bool = false
    ## The PL/Python procedural language (Spack `+python`).
    plpython: bool = false

  executable postgres:
    ## The database server.
    discard

  executable initdb:
    discard

  executable pg_ctl:
    discard

  executable psql:
    ## The interactive terminal.
    discard

  executable pg_dump:
    discard

  executable pg_dumpall:
    discard

  executable pg_restore:
    discard

  executable pg_basebackup:
    discard

  executable pg_isready:
    discard

  executable pg_config:
    discard

  library libPq:
    ## `libpq.so.5`, the client library, with its headers and `libpq.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("postgresqlSource")
    try:
      let options = postgresqlMesonOptions(
        icu = readConfigurable[bool]("package.postgresqlSource.icu"),
        libxml = readConfigurable[bool]("package.postgresqlSource.libxml"),
        plperl = readConfigurable[bool]("package.postgresqlSource.plperl"),
        plpython = readConfigurable[bool]("package.postgresqlSource.plpython"))
      let pkg = meson_package(srcDir = "./src", configureOptions = options)
      for name in PostgresqlExecutables:
        discard pkg.executable(name)
      discard pkg.library("libPq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=1.1.1"
    "readline"
    "zlib"
    "zstd >=1.4.0"
    "icu"
    "libxml2 >=2.6.23"
