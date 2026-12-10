## The `html-xml-utils` from-source recipe.
##
## What these cases guard: the pinned release and its digest, the command
## set (upstream's whole `bin_PROGRAMS` and `bin_SCRIPTS`, the same set the
## interface declares), the `libcurl` option and the configure options each
## setting renders, and that the build regenerates nothing the release
## tarball already ships.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/html-xml-utils/repro" as htmlXmlUtilsInterface

proc commandLines(): seq[string] =
  ## Every argument value the registered build actions carry.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

proc carried(needle: string): bool =
  commandLines().anyIt(it.contains(needle))

suite "htmlXmlUtilsSource pins the 8.8 release":
  test "fetches the W3C release tarball by digest":
    let versions = registeredVersions("htmlXmlUtilsSource")
    check versions.len == 1
    check versions[0].version == "8.8"
    check versions[0].version == HtmlXmlUtilsVersion
    check versions[0].sourceUrl == HtmlXmlUtilsSourceUrl

    let fetch = registeredFetchSpec("htmlXmlUtilsSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://www.w3.org/Tools/HTML-XML-utils/html-xml-utils-8.8.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "950027e1780787ca88271570aae890e0ac9b906f764554c2dee263d4cf7b74b8"
    # The tarball wraps its tree in one `html-xml-utils-8.8/` directory.
    check fetch.extractStrip == 1

suite "htmlXmlUtilsSource publishes upstream's whole command set":
  test "every program and the one script, as executables":
    let artifacts = registeredArtifacts("htmlXmlUtilsSource")
    check artifacts.len == 31
    check artifacts.allIt(it.kind == dakExecutable)
    check artifacts.mapIt(it.artifactName).sorted() ==
      HtmlXmlUtilsCommands.toSeq().sorted()
    for command in ["hxselect", "hxnormalize", "hxpipe", "hxunpipe",
                    "hxwls", "hxextract", "hxcite-mkbib"]:
      check command in HtmlXmlUtilsCommands

  test "the interface declares the same commands":
    # Two spellings of one package: the interface names its commands as
    # `executable` members, the recipe as the artifacts it stages. A
    # command added to one and not the other would resolve under one
    # realization only.
    let declared = registeredArtifacts("html-xml-utils")
    check declared.allIt(it.kind == dakExecutable)
    check declared.mapIt(it.artifactName).sorted() ==
      HtmlXmlUtilsCommands.toSeq().sorted()

suite "htmlXmlUtilsSource libcurl option":
  test "is registered and defaults to on":
    check HtmlXmlUtilsLibcurlConfigKey in registeredConfigKeys()
    check readConfigurable[bool](HtmlXmlUtilsLibcurlConfigKey) == true
    check htmlXmlUtilsLibcurlRequested()

  test "each setting renders its configure switch and no other":
    let on = htmlXmlUtilsConfigureOptions(libcurl = true)
    check "--with-libcurl" in on
    check "--without-libcurl" notin on
    let off = htmlXmlUtilsConfigureOptions(libcurl = false)
    check "--without-libcurl" in off
    check "--with-libcurl" notin off
    # Everything else is the same either way.
    check on.filterIt(not it.contains("libcurl")) ==
      off.filterIt(not it.contains("libcurl"))

  test "IDN libraries are kept out under both settings":
    for setting in [true, false]:
      let options = htmlXmlUtilsConfigureOptions(setting)
      check "--without-libidn2" in options
      check "--without-libidn" in options

  test "the registered build uses the default and checks configure found libcurl":
    check carried("--with-libcurl")
    check not carried("--without-libcurl")
    check carried(HtmlXmlUtilsLibcurlCheck)

  test "overriding the option selects the build without libcurl":
    setConfigurable[bool](HtmlXmlUtilsLibcurlConfigKey, false)
    try:
      check not htmlXmlUtilsLibcurlRequested()
      check htmlXmlUtilsConfigureOptions(htmlXmlUtilsLibcurlRequested()) ==
        htmlXmlUtilsConfigureOptions(libcurl = false)
    finally:
      resetConfigurable(HtmlXmlUtilsLibcurlConfigKey)
    check htmlXmlUtilsLibcurlRequested()

suite "htmlXmlUtilsSource dependency contract":
  test "declares libcurl as a library dependency":
    let deps = registeredBuildDeps("htmlXmlUtilsSource")
    check deps.anyIt(it.startsWith("curl"))

  test "regenerates nothing the release tarball ships":
    # `dtd.c`, `unent.c` (gperf), `html.c` (yacc) and `scan.c` (lex) are in
    # the tarball and newer than their sources, and `configure` is
    # generated. A generator appearing here would mean a patch had touched
    # one of their inputs.
    let nativeDeps = registeredNativeBuildDeps("htmlXmlUtilsSource")
    for absent in ["gperf", "bison", "byacc", "flex", "autoconf",
                   "automake", "autoreconf"]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "sed",
                 "grep", "awk", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))
