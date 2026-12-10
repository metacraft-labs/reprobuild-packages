## Interface and graph-shape tests for the Kvantum source recipe.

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

suite "kvantumSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("kvantumSource")
    check spec.url == KvantumSourceUrl
    check spec.url.startsWith(KvantumSourceRepository & "/releases/download/V" &
      KvantumVersion & "/")
    check spec.hashHex == KvantumSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("kvantumSource")
    check versions.len == 1
    check versions[0].version == KvantumVersion
    check versions[0].sourceRevision == "V" & KvantumVersion
    check versions[0].sourceUrl == KvantumSourceUrl
    check versions[0].sourceRepository == KvantumSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("kvantumSource") ==
      @KvantumNativeBuildDeps
    let buildDeps = registeredBuildDeps("kvantumSource")
    for dep in KvantumBuildDeps:
      check dep in buildDeps
    # The variant-gated dependencies are part of the static interface.
    for dep in ["kwindowsystem >=6.0", "libx11", "libxext"]:
      check dep in buildDeps
      check dep in registeredRuntimeDeps("kvantumSource")
    check "qt6-wayland >=6.6" in registeredRuntimeDeps("kvantumSource")

  test "builds the Qt6 style with the upstream defaults":
    resetBuildActionRegistry()
    buildKvantumSourcePackage()
    let configures = cmakeConfigureActions()
    check configures.len == 1
    let vars = configures[0].argByName("cacheVars").encodedValues()
    for value in KvantumBaseCacheVars:
      check value in vars
    check "WITHOUT_KF=OFF" in vars
    check "WITHOUT_X11=OFF" in vars
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "installs the style plugin under its own prefix":
    check KvantumPluginDirPatch.contains("${_Qt6_PLUGIN_INSTALL_DIR}/styles/")
    check KvantumPluginDirPatch.contains(
      "${CMAKE_INSTALL_PREFIX}/lib/plugins/styles/")
    check KvantumPluginDirPatch.endsWith("src/Kvantum/style/CMakeLists.txt")

  test "publishes the theme manager":
    let artifacts = registeredArtifacts("kvantumSource")
    check artifacts.mapIt(it.artifactName) == @["kvantummanager"]
    check artifacts[0].packageName == "kvantumSource"
    check artifacts[0].kind == dakExecutable
