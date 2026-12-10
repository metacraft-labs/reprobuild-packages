## GNU units built from the upstream 2.27 release tarball.
##
## GNU units converts quantities between units of measure and evaluates
## expressions with units (`units 1in cm`). The build installs `units`, its
## unit database under `share/units`, the manual page and the info manual.
##
## ## Source and digest
##
## The release tarball from ftp.gnu.org. Upstream publishes no checksum, only
## a detached OpenPGP signature (`.sig`), so the SHA-256 below was computed
## over bytes downloaded for this recipe; it equals the digest Nixpkgs pins
## for the same tarball, and that download's signature verifies under the
## maintainer's key in the GNU keyring (`gnu-keyring.gpg`).
##
## Build status: not built. Its readline and ncurses dependencies did not build
## in the cloud sandbox, so no V2 build of this recipe was reached.
##
## ## Build shape
##
## Autotools from the release tarball, which carries the generated parser
## (`parse.tab.c`) and documentation, so no bison or makeinfo runs. Line
## editing comes from readline, which configure detects on its own.
##
## * `--enable-relocation` makes `units` look for its database next to the
##   executable and in `../share/units` before the compiled-in path, so an
##   install tree works wherever it is unpacked. `--sharedstatedir=/usr/share`
##   puts the data files that upstream treats as updatable (currency, CPI,
##   crypto and metal prices) in the same `share/units` directory instead of
##   `/usr/com/units`, so the install has no absolute symlinks into a
##   directory outside the package.
## * `units_cur`, the Python currency updater, is not installed
##   (`ac_cv_path_PYTHON=no`; configure has no switch for it). It needs Python
##   with the `requests` module, which this catalog does not package. Nixpkgs
##   installs it by default (`enableCurrenciesUpdater`); the shipped
##   `currency.units` is used as is.
## * `-std=gnu17`, as Nixpkgs builds it: the sources predate C23, which GCC 15
##   makes the default.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UnitsVersion* = "2.27"
  UnitsSourceUrl* =
    "https://ftp.gnu.org/gnu/units/units-" & UnitsVersion & ".tar.gz"
  UnitsSourceSha256* =
    "e1bbdb09672e7c08eee986749e7a1629eb84a6bdf41f5a2a79d6804444abbe10"
  UnitsSourceRepository* = "https://git.savannah.gnu.org/git/units.git"
  UnitsConfigureOptions* = [
    "--enable-relocation",
    "--sharedstatedir=/usr/share",
    "ac_cv_path_PYTHON=no",
    # Quoted: the configure command line is run by a shell.
    "'CFLAGS=-O2 -std=gnu17'",
  ]
  UnitsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "grep",
    "diff",
  ]
  UnitsBuildDeps* = [
    "readline >=6.0",
    "ncurses >=6.0",
  ]

package unitsSource:
  versions:
    "2.27":
      sourceRevision = "v" & UnitsVersion
      sourceUrl = UnitsSourceUrl
      sourceRepository = UnitsSourceRepository

  fetch:
    url: UnitsSourceUrl
    sha256: UnitsSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The configure script and config.status run these, and path-mode
    ## edges see only declared tools.
    "awk"
    "sed"
    "grep"
    "diff"

  buildDeps:
    "readline >=6.0"
    ## readline's terminal library, libtinfow.
    "ncurses >=6.0"

  config:
    discard

  executable units:
    discard

  build:
    setCurrentOwningPackageOverride("unitsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @UnitsConfigureOptions)
      discard pkg.executable("units")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "readline >=6.0"
    "ncurses >=6.0"
