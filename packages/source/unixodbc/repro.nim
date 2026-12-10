## unixODBC built from its upstream release tarball.
##
## unixODBC is the ODBC driver manager most Unix ODBC drivers and bindings
## target: it provides `libodbc` (the driver manager), `libodbcinst` (driver
## and DSN configuration), `libodbccr` (the cursor library) and the `isql`
## and `iusql` interactive SQL clients.
##
## ## Source and digest
##
## unixODBC 2.3.14, the newest release on www.unixodbc.org and the newest
## `v2.3.14` tag upstream. Upstream publishes only an MD5 for the tarball
## (`unixODBC-2.3.14.tar.gz.md5`), so the SHA-256 below was computed over
## bytes downloaded from www.unixodbc.org; the GitHub release asset of the
## same name has the same SHA-256, and both match the published MD5.
##
## Verification: not built.
##
## ## Configuration
##
## Mirrors nixpkgs (`pkgs/by-name/un/unixodbc`): `--sysconfdir=/etc`, so the
## driver manager reads the system `odbc.ini` and `odbcinst.ini`, and
## `--disable-gui` (a no-op kept for compatibility). Nixpkgs and Spack
## expose no feature switches for it, and neither links readline, so `isql`
## is built without line editing here too; readline and editline are
## disabled explicitly so the build does not depend on what the host has.
## `--with-included-ltdl` uses the copy of libltdl in the tarball rather
## than whichever libltdl the host carries. iconv comes from the C library.
## The install hook writes empty `odbc.ini` and `odbcinst.ini` under
## `$DESTDIR/etc`, never into the host's `/etc`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UnixodbcVersion* = "2.3.14"
  UnixodbcSourceUrl* =
    "https://www.unixodbc.org/unixODBC-" & UnixodbcVersion & ".tar.gz"
  UnixodbcSourceHash* =
    "4e2814de3e01fc30b0b9f75e83bb5aba91ab0384ee951286504bb70205524771"
  UnixodbcSourceRepository* = "https://github.com/lurcher/unixODBC"
  UnixodbcConfigureOptions* = [
    "--sysconfdir=/etc",
    "--disable-gui",
    "--disable-static",
    "--enable-shared",
    "--disable-readline",
    "--disable-editline",
    "--with-included-ltdl",
  ]
  UnixodbcNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "sed",
    "grep",
    "make",
    "gcc >=11",
  ]
  UnixodbcExecutables* = ["isql", "iusql", "odbcinst", "odbc_config"]
  UnixodbcLibraries* = ["libOdbc", "libOdbcinst", "libOdbccr"]

package unixodbcSource:
  versions:
    "2.3.14":
      sourceRevision = "v" & UnixodbcVersion
      sourceUrl = UnixodbcSourceUrl
      sourceRepository = UnixodbcSourceRepository

  fetch:
    url: UnixodbcSourceUrl
    sha256: UnixodbcSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release tarball ships a generated `configure`; it and
    ## config.status run these tools.
    "awk"
    "cmp"
    "diff"
    "sed"
    "grep"
    "make"
    "gcc >=11"

  config:
    discard

  executable isql:
    ## The interactive SQL client (`isql DSN [user [password]]`).
    discard

  executable iusql:
    ## The UNICODE variant of `isql`.
    discard

  executable odbcinst:
    ## Installs and queries drivers and DSNs in `odbcinst.ini`.
    discard

  executable odbc_config:
    ## Prints the compile and link flags of the installed driver manager.
    discard

  library libOdbc:
    ## `libodbc.so.2`, the driver manager, with `odbc.pc`.
    discard

  library libOdbcinst:
    ## `libodbcinst.so.2`, the installer and configuration library.
    discard

  library libOdbccr:
    ## `libodbccr.so.2`, the cursor library.
    discard

  build:
    setCurrentOwningPackageOverride("unixodbcSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @UnixodbcConfigureOptions)
      for name in UnixodbcExecutables:
        discard pkg.executable(name)
      for name in UnixodbcLibraries:
        discard pkg.library(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
