## Contract tests for the aspell-en source recipe: the pinned dictionary
## release, the build with the catalog's aspell, and the install directory
## shared with the aspell recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import ../aspell/repro as aspellRecipe

proc makeVars(): seq[seq[string]] =
  resetBuildActionRegistry()
  buildAspellEnSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      for arg in action.call.arguments:
        if arg.name == "vars":
          result.add(arg.encodedValue.split('\x1f'))

suite "aspellEnSource source recipe":
  test "pins the GNU dictionary release":
    let spec = registeredFetchSpec("aspellEnSource")
    check spec.url == AspellEnSourceUrl
    check spec.url ==
      "https://ftp.gnu.org/gnu/aspell/dict/en/aspell6-en-2026.02.25-0.tar.bz2"
    check spec.hashHex == AspellEnSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("aspellEnSource")
    check versions.len == 1
    check versions[0].version == AspellEnVersion
    check versions[0].sourceUrl == AspellEnSourceUrl
    check versions[0].sourceRepository == AspellEnSourceRepository

  test "compiles the word lists with the catalog's aspell":
    check registeredAuthoredNativeBuildDeps("aspellEnSource") ==
      @AspellEnNativeBuildDeps
    check registeredBuildDeps("aspellEnSource").len == 0
    check registeredRuntimeDeps("aspellEnSource") == @["aspell >=0.60"]

  test "installs where the aspell recipe looks":
    check AspellEnDictDir == aspellRecipe.AspellDictDir
    let all = makeVars()
    check all.len == 2  # build and install
    for vars in all:
      for value in AspellEnMakeVars:
        check value in vars

  test "writes the Makefile upstream's configure would, without running it":
    resetBuildActionRegistry()
    buildAspellEnSourcePackage()
    var seen = false
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        for arg in action.call.arguments:
          if AspellEnMakefilePatch in arg.encodedValue:
            seen = true
    check seen

  test "publishes the dictionary tree":
    let artifacts = registeredArtifacts("aspellEnSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "aspellEnDicts"
    check artifacts[0].kind == dakFiles
