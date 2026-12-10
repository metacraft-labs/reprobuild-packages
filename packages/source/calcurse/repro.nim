## calcurse, the terminal calendar and to-do list, built from its upstream
## release tarball.
##
## Source: the calcurse.org release tarball for 4.9.1, the latest stable
## release. Upstream publishes an MD5 sum and a detached signature, not a
## SHA-256; the SHA-256 below was computed over the bytes downloaded from
## calcurse.org, which match upstream's published MD5
## (`9d65755804784eee2d166e3bca9c4c06`) and the SHA-256 Nixpkgs pins for the
## same file. Built in the cloud sandbox (V2): `repro build` in path mode
## against the catalog's ncurses, and the result's `calcurse --version`
## printed 4.9.1.
##
## Build: upstream's autotools project, as Nixpkgs (`calcurse`) builds it:
## ncurses for the interface and gettext for the message catalogs. The
## catalog's ncurses is the wide-character build with terminfo split out, so
## `LIBS=-ltinfow` adds the terminfo library the way `nano` does; configure
## finds `ncursesw` itself. Upstream's man
## page and manual are shipped pre-rendered, so AsciiDoc is not needed
## (`--without-asciidoc`).
##
## Left out: Nixpkgs also wraps the `calcurse-caldav` helper with its Python
## modules (httplib2, oauth2client). Upstream installs that script as is; it
## needs `python3` and those modules at run time only, and the catalog has no
## recipe for them, so the script is installed but its modules are not
## provided.
##
## Options: `nls` (default on, as in Nixpkgs, which builds with gettext)
## selects Native Language Support.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CalcurseVersion* = "4.9.1"
  CalcurseSourceUrl* =
    "https://calcurse.org/files/calcurse-" & CalcurseVersion & ".tar.gz"
  CalcurseSourceHash* =
    "111f58413e62d47e6eda5807f63b589a2b458e4bf3c80f156ded0107957aa675"
  CalcurseSourceRepository* = "https://git.calcurse.org/calcurse.git"
  CalcurseNativeBuildDeps* = [
    "awk",
    "make",
    "gcc >=11",
    # msgfmt and xgettext, for the message catalogs.
    "gettext",
  ]
  CalcurseBuildDeps* = [
    "ncurses >=6.0",
  ]
  CalcurseConfigureOptions* = [
    "--without-asciidoc",
    "LIBS=-ltinfow",
  ]
  CalcurseNlsConfigKey* = "package.calcurseSource.nls"
    ## The key of the `nls` configurable the `config:` block declares.

func calcurseConfigureOptions*(nls: bool = true): seq[string] =
  ## The configure options for a build with or without Native Language
  ## Support. Rendered here so the build and the tests cannot disagree.
  result = @CalcurseConfigureOptions
  if not nls:
    result.add("--disable-nls")

proc calcurseNlsRequested*(): bool =
  ## The `nls` configurable, `true` unless overridden. Read through the
  ## key-only reader, so a misspelt key fails instead of answering with a
  ## default.
  readConfigurable[bool](CalcurseNlsConfigKey)

package calcurseSource:
  versions:
    "4.9.1":
      sourceRevision = "v" & CalcurseVersion
      sourceUrl = CalcurseSourceUrl
      sourceRepository = CalcurseSourceRepository

  fetch:
    url: CalcurseSourceUrl
    sha256: CalcurseSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "make"
    "gcc >=11"
    "gettext"

  buildDeps:
    "ncurses >=6.0"

  config:
    ## Native Language Support: build and install the message catalogs.
    nls: bool = true

  executable calcurse:
    discard

  build:
    setCurrentOwningPackageOverride("calcurseSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = calcurseConfigureOptions(calcurseNlsRequested()))
      discard pkg.executable("calcurse")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
