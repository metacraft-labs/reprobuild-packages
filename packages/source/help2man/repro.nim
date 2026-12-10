## GNU help2man built from its upstream 1.49.3 release.
##
## help2man writes a man page from a program's `--help` and `--version`
## output. It is a Perl script: `configure` finds Perl and a C compiler,
## and `make` generates `help2man` from `help2man.PL` with that Perl,
## which therefore stays its interpreter at run time. The release
## tarball ships `help2man.1` and `help2man.info` already generated and
## newer than their sources, so neither help2man itself nor makeinfo is
## needed to build them. `make install` installs `bin/help2man`,
## `share/man/man1/help2man.1` and `share/info/help2man.info`.
##
## Source: the ftp.gnu.org release tarball. GNU publishes a detached
## signature and no checksum, so the SHA-256 below was computed from the
## bytes downloaded for this recipe; the signature verified against the
## GNU keyring, and the digest equals the ones nixpkgs and Spack record.
##
## Prior art: nixpkgs `pkgs/by-name/he/help2man/package.nix` passes
## `--enable-nls` with gettext, Perl's `Locale::gettext` and libintl, and
## wraps the script so it finds `Locale::gettext`; Spack's
## `help2man/package.py` passes no configure arguments, so configure
## detects NLS, and it ends up off without `Locale::gettext`. The `nls` option
## below mirrors that choice with Spack's outcome as the default: the
## catalog's Perl does not provide `Locale::gettext`. With `nls = true`
## the build also produces the localised pages and the `bindtextdomain.so`
## preload, and needs gettext's `msgfmt`.
##
## Status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Help2manVersion* = "1.49.3"
  Help2manSourceUrl* =
    "https://ftp.gnu.org/gnu/help2man/help2man-" & Help2manVersion & ".tar.xz"
  Help2manSourceHash* =
    "4d7e4fdef2eca6afe07a2682151cea78781e0a4e8f9622142d9f70c083a2fd4f"
  Help2manSourceRepository* = "https://git.savannah.gnu.org/git/help2man.git"
  Help2manNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl >=5.8",
  ]
  Help2manRuntimeDeps* = [
    "perl >=5.8",
  ]

proc help2manConfigureOptions*(nls = false): seq[string] =
  ## `--disable-nls` keeps the build to the Perl script and its English
  ## pages; `--enable-nls` adds the translations and the preload library.
  @[if nls: "--enable-nls" else: "--disable-nls"]

package help2manSource:
  versions:
    "1.49.3":
      sourceRevision = "v" & Help2manVersion
      sourceUrl = Help2manSourceUrl
      sourceRepository = Help2manSourceRepository

  fetch:
    url: Help2manSourceUrl
    sha256: Help2manSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## configure calls `AC_PROG_CC` unconditionally; the compiler builds
    ## only `bindtextdomain.so`, and only with NLS.
    "gcc >=11"
    ## `make` generates the script from `help2man.PL`.
    "perl >=5.8"

  config:
    ## Build the localised man and info pages and the `bindtextdomain.so`
    ## preload that `help2man --locale` uses (nixpkgs: `--enable-nls`).
    nls: bool = false

  executable help2man:
    ## `bin/help2man`, with its man and info pages.
    discard

  build:
    setCurrentOwningPackageOverride("help2manSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = help2manConfigureOptions(
          readConfigurable[bool]("package.help2manSource.nls")))
      discard pkg.executable("help2man")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The installed script runs under the Perl that generated it.
    "perl >=5.8"
