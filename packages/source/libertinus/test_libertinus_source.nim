## Contract tests for the Libertinus source recipe: the pinned release
## archive and the OTF and TTF faces it installs.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc shellCommands(): seq[string] =
  resetDslPortShellStateForPackage("libertinusSource")
  buildLibertinusSourcePackage()
  registeredShellActions("libertinusSource").mapIt(it.command)

suite "libertinusSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("libertinusSource")
    check spec.url == LibertinusSourceUrl
    check spec.url.startsWith(LibertinusSourceRepository &
      "/releases/download/v" & LibertinusVersion & "/")
    check spec.hashHex == LibertinusSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("libertinusSource")
    check versions.len == 1
    check versions[0].version == LibertinusVersion
    check versions[0].sourceRepository == LibertinusSourceRepository

  test "installs both the OTF and the TTF faces":
    check registeredAuthoredNativeBuildDeps("libertinusSource") ==
      @LibertinusNativeBuildDeps
    check registeredBuildDeps("libertinusSource").len == 0
    check registeredRuntimeDeps("libertinusSource").len == 0
    check LibertinusFaces.len == 14
    let commands = shellCommands()
    check commands.anyIt("static/OTF/*.otf" in it and
      "$out/" & LibertinusOpentypeDir in it)
    check commands.anyIt("static/TTF/*.ttf" in it and
      "$out/" & LibertinusTruetypeDir in it)
    check commands.anyIt("OFL.txt" in it)
    check commands.allIt("WOFF2" notin it)

  test "publishes the fonts collection":
    let artifacts = registeredArtifacts("libertinusSource")
    check artifacts.mapIt(it.artifactName) == @["fonts"]
    check artifacts[0].kind == dakFiles
