## Contract tests for the TeX Gyre source recipe: the pinned GUST zip, its
## unpacking with `unzip`, and the license shipped beside the recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const LicenseText = staticRead(currentSourcePath().parentDir / TexGyreLicense)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("texGyreFontsSource")
  buildTexGyreFontsSourcePackage()
  registeredShellActions("texGyreFontsSource").mapIt(it.command)

suite "texGyreFontsSource source recipe":
  test "pins the GUST release zip as a verified file":
    let spec = registeredFetchSpec("texGyreFontsSource")
    check spec.url == TexGyreSourceUrl
    check spec.url.startsWith(TexGyreSourceRepository & "/whole/")
    check "2_609" in spec.url
    check spec.hashHex == TexGyreSourceHash
    check spec.hashAlg == dshaSha256
    # The fetch engine's extractor is tar; a zip is taken whole and
    # unpacked by the build.
    check spec.kind == dfkDataFile
    let versions = registeredVersions("texGyreFontsSource")
    check versions.len == 1
    check versions[0].version == TexGyreVersion

  test "unpacks the OTFs with unzip":
    check registeredAuthoredNativeBuildDeps("texGyreFontsSource") ==
      @TexGyreNativeBuildDeps
    check registeredBuildDeps("texGyreFontsSource").len == 0
    check registeredRuntimeDeps("texGyreFontsSource").len == 0
    let commands = shellCommands()
    check commands.anyIt(it.startsWith("unzip ") and
      "$extracted/source" in it and "'*.otf'" in it and
      "$out/" & TexGyreFontDir in it)

  test "ships the GUST Font License":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & TexGyreLicense in it)
    check "version 1.0, dated 22 June 2009, of the GUST Font License" in
      LicenseText

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("texGyreFontsSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
