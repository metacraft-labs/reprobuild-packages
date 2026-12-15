## Universal Ctags — from-source realization of the `ctags` package.
##
## The catalog identity is `ctags` (provisioned from `nixpkgs#universal-ctags`
## by the engine's standard library), so this recipe lives under the tool's
## name and the from-source resolver reaches it as `packages/source/ctags`.
##
## Source: the 6.2.1 release tarball. It ships a generated `configure`
## script and the generated parser sources (`optlib/*.c`, `peg/*.c`), so the
## build needs neither autoreconf nor Perl nor the PEG compiler. The SHA-256
## below was computed over the tarball downloaded from the release URL;
## upstream publishes no checksum file for its release assets.
##
## Status: built with the engine on x86_64 Linux (`repro build
## packages/source/ctags`, tools from PATH, with the catalog's libxml2,
## PCRE2 and libseccomp built from their recipes). `ctags --version` lists
## the xpath, pcre2 and sandbox features and no build date; ctags tags C,
## Python and a Maven POM (through libxml2), and runs a `{pcre2}` regex.
## ctags and optscript link those three libraries from their recipes'
## install trees; readtags links only libc.
##
## Prior art: Nixpkgs `pkgs/by-name/un/universal-ctags/package.nix` and
## Spack `universal_ctags/package.py`. Mirrored from Nixpkgs:
##
## * `--enable-tmpdir=/tmp`;
## * the patch that drops the `Compiled: __DATE__, __TIME__` line from
##   `ctags --version`, applied here as a `sed` over `main/options.c`, so the
##   binary does not record the build date;
## * the libxml2, PCRE2 and libseccomp features, each a configurable below
##   that defaults on as in Nixpkgs. The configure switch is passed
##   explicitly (`--enable-<feature>`), so a missing library fails the
##   configure step instead of silently dropping the feature.
##
## Deviations from Nixpkgs:
##
## * JSON (jansson) and YAML (libyaml) output are disabled: the catalog has
##   no Linux identity for either library yet.
## * Man pages are not generated: the tarball ships only the reStructuredText
##   sources and the catalog has no docutils (`rst2man`) identity.
## * `--disable-external-sort`: ctags sorts tag files itself instead of
##   running whichever `sort` the build host had when configure probed it.
## * `ac_cv_prog_perl_found=no` and `--without-pegof` keep the shipped
##   generated parser sources instead of regenerating them with whatever
##   Perl or PEG compiler the build host happens to have.
## * No `universal-ctags` alias symlink.
##
## Spack declares no variants for this package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CtagsVersion* = "6.2.1"
  CtagsUrl* = "https://github.com/universal-ctags/ctags/releases/download/v" &
    CtagsVersion & "/universal-ctags-" & CtagsVersion & ".tar.gz"
  CtagsSha256* =
    "2c63efe9e0e083dc50e6fdd8c5414781cc8873d8c8940cf553c01870ed962f8c"

  CtagsXmlConfigKey* = "package.ctagsSource.xml"
    ## Key of the `xml` configurable: libxml2-based parsers (XML, HTML
    ## metadata, Maven POM, Ant, XSLT, ...).
  CtagsPcre2ConfigKey* = "package.ctagsSource.pcre2"
    ## Key of the `pcre2` configurable: the `{pcre2}` regex flavour in
    ## optlib parsers and `--regex-<LANG>` options.
  CtagsSeccompConfigKey* = "package.ctagsSource.seccomp"
    ## Key of the `seccomp` configurable: the `--_interactive=sandbox` mode.

  CtagsDropBuildDatePatch* =
    "sed -i '/__DATE__, __TIME__/d' src/main/options.c"
    ## Applied before configure; mirrors the Nixpkgs patch that removes the
    ## build date and time from `ctags --version`.

func ctagsConfigureOptions*(xml, pcre2, seccomp: bool): seq[string] =
  ## The configure flags for the given feature selection. Pure, so the build
  ## block and the contract test cannot disagree.
  result = @[
    "--enable-tmpdir=/tmp",
    "--disable-external-sort",
    "--disable-json",
    "--disable-yaml",
    "--without-rst2man",
    "--without-pegof",
    "ac_cv_prog_perl_found=no",
  ]
  result.add(if xml: "--enable-xml" else: "--disable-xml")
  result.add(if pcre2: "--enable-pcre2" else: "--disable-pcre2")
  result.add(if seccomp: "--enable-seccomp" else: "--disable-seccomp")

proc ctagsXmlRequested*(): bool =
  readConfigurable[bool](CtagsXmlConfigKey)

proc ctagsPcre2Requested*(): bool =
  readConfigurable[bool](CtagsPcre2ConfigKey)

proc ctagsSeccompRequested*(): bool =
  readConfigurable[bool](CtagsSeccompConfigKey)

package ctagsSource:

  versions:
    "6.2.1":
      sourceRevision = "v6.2.1"
      sourceUrl = "https://github.com/universal-ctags/ctags/releases/download/v6.2.1/universal-ctags-6.2.1.tar.gz"
      sourceRepository = "https://github.com/universal-ctags/ctags"

  fetch:
    url: "https://github.com/universal-ctags/ctags/releases/download/v6.2.1/universal-ctags-6.2.1.tar.gz"
    sha256: "2c63efe9e0e083dc50e6fdd8c5414781cc8873d8c8940cf553c01870ed962f8c"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # configure finds libxml2, PCRE2 and libseccomp through pkg-config.
    "pkg-config"
    # The generated configure script and the build-date patch.
    "sed"
    "grep"
    "awk"

  buildDeps:
    # Upstream's configure floor for the XML parsers.
    "libxml2 >=2.7.7"
    # configure asks pkg-config for `libpcre2-8`.
    "pcre2"
    when defined(linux):
      "libseccomp"

  config:
    ## Each switch maps to `--enable-<feature>` / `--disable-<feature>`.
    ## The libraries stay declared above either way. `seccomp` only applies
    ## on Linux; elsewhere the feature is always disabled.
    xml: bool = true
    pcre2: bool = true
    seccomp: bool = true

  executable ctags:
    discard

  executable readtags:
    ## Reads and filters tag files; installed by default (`--disable-readcmd`
    ## would omit it).
    discard

  executable optscript:
    ## The PostScript-like interpreter ctags embeds, installed alongside.
    discard

  build:
    setCurrentOwningPackageOverride("ctagsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = ctagsConfigureOptions(
          xml = ctagsXmlRequested(),
          pcre2 = ctagsPcre2Requested(),
          seccomp = defined(linux) and ctagsSeccompRequested()),
        srcPatches = @[CtagsDropBuildDatePatch])
      discard pkg.executable("ctags")
      discard pkg.executable("readtags")
      discard pkg.executable("optscript")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The binaries link the shared libraries of these catalog packages (each
    # builds shared-only). Declared whether or not the matching configurable
    # is on, like the build dependencies above.
    "libxml2"
    "pcre2"
    when defined(linux):
      "libseccomp"
