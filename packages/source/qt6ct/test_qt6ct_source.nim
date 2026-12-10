## Interface and graph-shape tests for the qt6ct source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc cmakeConfigureActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      result.add(action)

suite "qt6ctSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("qt6ctSource")
    check spec.url == Qt6ctSourceUrl
    check spec.url.endsWith("/qt6ct/" & Qt6ctVersion & "/qt6ct-" &
      Qt6ctVersion & ".tar.xz")
    check spec.hashHex == Qt6ctSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("qt6ctSource")
    check versions.len == 1
    check versions[0].version == Qt6ctVersion
    check versions[0].sourceRevision == Qt6ctVersion
    check versions[0].sourceUrl == Qt6ctSourceUrl
    check versions[0].sourceRepository == Qt6ctSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("qt6ctSource") ==
      @Qt6ctNativeBuildDeps
    # The DSL appends the display stack every Qt6 consumer needs
    # (libxkbcommon and mesa) after the authored entries.
    check registeredBuildDeps("qt6ctSource") ==
      @Qt6ctBuildDeps & @["libxkbcommon >=1.5", "mesa >=23.3"]
    check registeredRuntimeDeps("qt6ctSource") == @Qt6ctRuntimeDeps

  test "installs the plugins under its own prefix":
    resetBuildActionRegistry()
    buildQt6ctSourcePackage()
    let configures = cmakeConfigureActions()
    check configures.len == 1
    let vars = configures[0].argByName("cacheVars").encodedValues()
    for value in Qt6ctCacheVars:
      check value in vars
    check "PLUGINDIR=/usr/lib/plugins" in vars
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "publishes the settings application":
    let artifacts = registeredArtifacts("qt6ctSource")
    check artifacts.mapIt(it.artifactName) == @["qt6ct"]
    check artifacts[0].packageName == "qt6ctSource"
    check artifacts[0].kind == dakExecutable
