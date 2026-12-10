## Contract tests for the hunspell-dictionaries source recipe: the pinned
## LibreOffice dictionaries tarball, a licence for every language directory,
## the generated install rules and the three options.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc makeVars(): seq[seq[string]] =
  resetBuildActionRegistry()
  buildHunspellDictionariesSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      for arg in action.call.arguments:
        if arg.name == "vars":
          result.add(arg.encodedValue.split('\x1f'))

suite "hunspellDictionariesSource source recipe":
  test "pins the published LibreOffice dictionaries tarball":
    let spec = registeredFetchSpec("hunspellDictionariesSource")
    check spec.url == HunspellDictionariesSourceUrl
    check spec.url == "https://download.documentfoundation.org/libreoffice/" &
      "src/26.8.3/libreoffice-dictionaries-26.8.3.1.tar.xz"
    check spec.hashHex == HunspellDictionariesSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("hunspellDictionariesSource")
    check versions.len == 1
    check versions[0].version == HunspellDictionariesVersion
    check versions[0].sourceRevision == "libreoffice-26.8.3.1"

  test "records a licence for every language directory":
    check DictionaryDirectories.len == 67
    check DictionaryLicences.mapIt(it[0]) == @DictionaryDirectories
    for (dir, licence) in DictionaryLicences:
      check licence.strip().len > 0

  test "declares the tools of the install rule and mythes' index writer":
    check registeredAuthoredNativeBuildDeps("hunspellDictionariesSource") ==
      @HunspellDictionariesNativeBuildDeps
    check registeredBuildDeps("hunspellDictionariesSource").len == 0
    check registeredRuntimeDeps("hunspellDictionariesSource").len == 0

  test "replaces upstream's gbuild Makefile":
    check DictionariesMakefilePatch.endsWith(" > src/dictionaries/Makefile")
    check "\nall:\n\t" in DictionariesMakefile
    check "\ninstall: all\n\t" in DictionariesMakefile
    check "$(TH_GEN_IDX)" in DictionariesMakefile
    for dir in ["hunspell-dictionaries", "hunspell", "hyphen", "mythes"]:
      check ("../" & dir & "/") in DictionariesMakefile or
        ("$$root/" & dir) in DictionariesMakefile
    # Recipe lines of a Makefile start with a tab, never with spaces.
    for line in DictionariesMakefile.splitLines():
      check not line.startsWith("  ")

  test "default options install everything":
    let all = makeVars()
    check all.len == 2  # build and install
    for vars in all:
      check "LANGUAGES=all" in vars
      check "HYPHENATION=yes" in vars
      check "THESAURUS=yes" in vars

  test "the options select languages and kinds of file":
    check dictionariesMakeVars("en, de,fr_FR", false, true) ==
      @["LANGUAGES=en,de,fr_FR", "HYPHENATION=no", "THESAURUS=yes"]
    check dictionariesMakeVars("all", true, false)[2] == "THESAURUS=no"
    expect ValueError:
      discard dictionariesMakeVars("en,xx_XX", true, true)
    expect ValueError:
      discard dictionariesMakeVars("", true, true)

  test "publishes the data tree":
    let artifacts = registeredArtifacts("hunspellDictionariesSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "hunspellDictionaries"
    check artifacts[0].kind == dakFiles
