## `html-xml-utils` built from the W3C's 8.8 release source distribution.
##
## HTML-XML-utils is a set of small filters for HTML and XML (`hxselect`,
## `hxnormalize`, `hxpipe`, `hxwls`, ...), the everyday way to script a web
## page or a generated document from the shell. Upstream publishes source
## releases only, so this recipe is the package's one realization here.
##
## ## What the version pins, and where the digest comes from
##
## 8.8, upstream's newest release
## (https://www.w3.org/Tools/HTML-XML-utils/). Upstream publishes no
## checksum or signature for its tarballs; `HtmlXmlUtilsSourceSha256` was
## computed over the 434,009-byte tarball downloaded from the URL below
## (2026-12-10), and it is also the SHA-256 Homebrew records for the same
## URL.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this
## recipe, against the build environment's libcurl, then `hxselect` and
## `hxnormalize` run on a fixture page.
##
## ## Prior art, and what this recipe mirrors
##
## nixpkgs (`pkgs/by-name/ht/html-xml-utils`) builds 8.7 with libcurl
## (`curl` in `buildInputs`), `gperf` and a GCC 15 patch to `dtd.hash`.
## 8.8 carries that prototype fix itself, so the patch is not needed, and
## with `dtd.hash` untouched the shipped `dtd.c` (newer than its source,
## like the shipped `html.c`, `scan.c` and `unent.c`) is used as it is:
## neither `gperf` nor a parser or scanner generator runs. Spack has no
## package for it.
##
## ## The one option: libcurl
##
## Without libcurl the tools still read `http:` URLs through upstream's own
## small client; with it they read every scheme libcurl speaks (`https:`
## among them). The `libcurl` configurable (`package.htmlXmlUtilsSource.
## libcurl`) defaults to on, as nixpkgs builds it, and turns into
## `--with-libcurl` / `--without-libcurl`. Upstream's configure quietly
## falls back to its own client when it cannot use libcurl, so with the
## option on the build checks `config.h` after configure and stops if
## libcurl was not found, instead of shipping the smaller tool set under the
## option's name. The dependency on `curl` is declared either way, because
## dependency blocks are resolved when the recipe is compiled.
##
## IDN support (libidn2 / libidn) is switched off explicitly: the catalog
## has no libidn2 recipe, and a host copy found by configure would be a
## dependency this recipe has not declared. nixpkgs does not provide it to
## this package either.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HtmlXmlUtilsVersion* = "8.8"
  HtmlXmlUtilsSourceUrl* =
    "https://www.w3.org/Tools/HTML-XML-utils/html-xml-utils-" &
      HtmlXmlUtilsVersion & ".tar.gz"
  HtmlXmlUtilsSourceSha256* =
    "950027e1780787ca88271570aae890e0ac9b906f764554c2dee263d4cf7b74b8"

  HtmlXmlUtilsLibcurlConfigKey* = "package.htmlXmlUtilsSource.libcurl"
    ## The key of the `libcurl` configurable the `config:` block declares.

  HtmlXmlUtilsCommands* = [
    # Upstream's `bin_PROGRAMS` (Makefile.am), in its order, then its one
    # `bin_SCRIPTS` entry.
    "hxaddid", "hxcite", "hxcount", "hxextract", "hxclean", "hxcopy",
    "hxprune", "hxnsxml", "hxprintlinks", "hxincl", "hxindex", "hxmkbib",
    "hxmultitoc", "hxname2id", "hxnormalize", "hxnum", "hxpipe",
    "hxremove", "hxselect", "hxtabletrans", "hxtoc", "hxuncdata",
    "hxunent", "hxunpipe", "hxunxmlns", "hxwls", "hxxmlns", "hxref",
    "xml2asc", "asc2xml",
    "hxcite-mkbib",
  ]

  # Run in the build directory after configure: with the option on, a
  # configure that settled for upstream's own HTTP client is an error.
  HtmlXmlUtilsLibcurlCheck* =
    "grep -q '^#define HAVE_LIBCURL 1' config.h || " &
    "{ echo 'html-xml-utils: configure did not find a usable libcurl " &
    "(the libcurl option is on)' >&2; exit 1; }"

proc htmlXmlUtilsConfigureOptions*(libcurl: bool): seq[string] =
  ## The configure options for one setting of the `libcurl` option.
  result = @[
    # The generated `configure`, `Makefile.in` and sources are in the
    # tarball; nothing is regenerated.
    "--disable-dependency-tracking",
    # Kept out explicitly; see the module header.
    "--without-libidn2",
    "--without-libidn",
  ]
  result.add(if libcurl: "--with-libcurl" else: "--without-libcurl")

proc htmlXmlUtilsLibcurlRequested*(): bool =
  ## The `libcurl` configurable, `true` unless overridden. Read through the
  ## key-only reader, so a misspelt key fails instead of answering with a
  ## default.
  readConfigurable[bool](HtmlXmlUtilsLibcurlConfigKey)

package htmlXmlUtilsSource:
  versions:
    "8.8":
      sourceRevision = HtmlXmlUtilsVersion
      sourceUrl = HtmlXmlUtilsSourceUrl
      sourceRepository = "https://www.w3.org/Tools/HTML-XML-utils/"

  fetch:
    url: HtmlXmlUtilsSourceUrl
    sha256: HtmlXmlUtilsSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes, and the libcurl check after configure.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # libcurl, for the `libcurl` option (on by default). 7.9.7 is the
    # oldest release upstream's configure accepts.
    "curl >=7.9.7"

  config:
    ## Build against libcurl, so the tools read every URL scheme libcurl
    ## speaks rather than `http:` alone. On by default, as nixpkgs builds
    ## it; see the module header.
    libcurl: bool = true

  executable hxaddid:
    discard
  executable hxcite:
    discard
  executable `hxcite-mkbib`:
    discard
  executable hxclean:
    discard
  executable hxcopy:
    discard
  executable hxcount:
    discard
  executable hxextract:
    discard
  executable hxincl:
    discard
  executable hxindex:
    discard
  executable hxmkbib:
    discard
  executable hxmultitoc:
    discard
  executable hxname2id:
    discard
  executable hxnormalize:
    discard
  executable hxnsxml:
    discard
  executable hxnum:
    discard
  executable hxpipe:
    discard
  executable hxprintlinks:
    discard
  executable hxprune:
    discard
  executable hxref:
    discard
  executable hxremove:
    discard
  executable hxselect:
    discard
  executable hxtabletrans:
    discard
  executable hxtoc:
    discard
  executable hxuncdata:
    discard
  executable hxunent:
    discard
  executable hxunpipe:
    discard
  executable hxunxmlns:
    discard
  executable hxwls:
    discard
  executable hxxmlns:
    discard
  executable xml2asc:
    discard
  executable asc2xml:
    discard

  build:
    setCurrentOwningPackageOverride("htmlXmlUtilsSource")
    try:
      let libcurl = htmlXmlUtilsLibcurlRequested()
      var postConfigure: seq[string] = @[]
      if libcurl:
        postConfigure.add(HtmlXmlUtilsLibcurlCheck)
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = htmlXmlUtilsConfigureOptions(libcurl),
        postConfigureCommands = postConfigure)
      for command in HtmlXmlUtilsCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
