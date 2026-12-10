## Contract tests for the Caladea source recipe: the pinned archive, the
## installed faces and the Cambria alias that makes the substitution.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const AliasSnippet = staticRead(currentSourcePath().parentDir / CaladeaFontconfigSnippet)

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("caladeaSource")
  buildCaladeaSourcePackage()
  registeredShellActions("caladeaSource").mapIt(it.command)

suite "caladeaSource source recipe":
  test "pins the orig tarball of the upstream commit":
    let spec = registeredFetchSpec("caladeaSource")
    check spec.url == CaladeaSourceUrl
    check spec.hashHex == CaladeaSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("caladeaSource")
    check versions.len == 1
    check versions[0].version == CaladeaVersion
    check versions[0].sourceRevision == CaladeaUpstreamCommit
    check versions[0].sourceRepository == CaladeaSourceRepository

  test "copies the fonts and builds nothing":
    check registeredAuthoredNativeBuildDeps("caladeaSource") ==
      @CaladeaNativeBuildDeps
    check registeredBuildDeps("caladeaSource").len == 0
    check registeredRuntimeDeps("caladeaSource").len == 0
    let commands = shellCommands()
    for face in CaladeaFaces:
      check commands.anyIt("fonts/ttf/" & face in it and
        "$out/" & CaladeaFontDir in it)
    check commands.anyIt("OFL.txt" in it)

  test "enables the Cambria alias from etc/fonts/conf.d":
    let commands = shellCommands()
    check commands.anyIt("$extracted/../" & CaladeaFontconfigSnippet in it and
      "$out/share/fontconfig/conf.avail/" in it)
    check commands.anyIt("${OUT_MIRROR}/etc/fonts/conf.d/" &
      CaladeaFontconfigSnippet in it)
    check "<family>Cambria</family>" in AliasSnippet
    check "<accept>\n      <family>Caladea</family>" in AliasSnippet

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("caladeaSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
