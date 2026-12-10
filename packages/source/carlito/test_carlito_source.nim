## Contract tests for the Carlito source recipe: the pinned archive, the
## installed faces and the Calibri alias that makes the substitution.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const AliasSnippet = staticRead(currentSourcePath().parentDir / CarlitoFontconfigSnippet)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("carlitoSource")
  buildCarlitoSourcePackage()
  registeredShellActions("carlitoSource").mapIt(it.command)

suite "carlitoSource source recipe":
  test "pins the orig tarball of the upstream commit":
    let spec = registeredFetchSpec("carlitoSource")
    check spec.url == CarlitoSourceUrl
    check spec.hashHex == CarlitoSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("carlitoSource")
    check versions.len == 1
    check versions[0].version == CarlitoVersion
    check versions[0].sourceRevision == CarlitoUpstreamCommit
    check versions[0].sourceRepository == CarlitoSourceRepository

  test "copies the fonts and builds nothing":
    check registeredAuthoredNativeBuildDeps("carlitoSource") ==
      @CarlitoNativeBuildDeps
    check registeredBuildDeps("carlitoSource").len == 0
    check registeredRuntimeDeps("carlitoSource").len == 0
    let commands = shellCommands()
    for face in CarlitoFaces:
      check commands.anyIt("fonts/ttf/" & face in it and
        "$out/" & CarlitoFontDir in it)
    check commands.anyIt("OFL.txt" in it)

  test "enables the Calibri alias from etc/fonts/conf.d":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & CarlitoFontconfigSnippet in it and
      "$out/share/fontconfig/conf.avail/" in it)
    check commands.anyIt("${OUT_MIRROR}/etc/fonts/conf.d/" &
      CarlitoFontconfigSnippet in it)
    check "<family>Calibri</family>" in AliasSnippet
    check "<accept>\n      <family>Carlito</family>" in AliasSnippet

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("carlitoSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
