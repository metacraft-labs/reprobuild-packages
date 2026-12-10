## Interface and graph-shape tests for the fastfetch source recipe.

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

suite "fastfetchSource source recipe":
  test "pins the tag commit as a git archive":
    let spec = registeredFetchSpec("fastfetchSource")
    check spec.kind == dfkGitArchive
    check spec.url == FastfetchSourceRepository
    check spec.hashHex == FastfetchArchiveSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0
    check FastfetchCommit.len == 40
    check FastfetchTreeId.len == 40

    let versions = registeredVersions("fastfetchSource")
    check versions.len == 1
    check versions[0].version == FastfetchVersion
    check versions[0].sourceRevision == FastfetchVersion
    check versions[0].sourceRepository == FastfetchSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fastfetchSource") ==
      @FastfetchNativeBuildDeps
    check registeredBuildDeps("fastfetchSource") == @FastfetchBuildDeps
    check registeredRuntimeDeps("fastfetchSource") == @FastfetchRuntimeDeps

  test "the feature configurables are registered with their defaults":
    let keys = registeredConfigKeys()
    for key in [FastfetchDbusSupportKey, FastfetchWaylandSupportKey,
                FastfetchDrmSupportKey, FastfetchGioSupportKey,
                FastfetchSqliteSupportKey, FastfetchFlashfetchKey]:
      check key in keys
    check readConfigurable[bool](FastfetchDbusSupportKey)
    check readConfigurable[bool](FastfetchWaylandSupportKey)
    check readConfigurable[bool](FastfetchDrmSupportKey)
    check readConfigurable[bool](FastfetchGioSupportKey)
    check readConfigurable[bool](FastfetchSqliteSupportKey)
    check not readConfigurable[bool](FastfetchFlashfetchKey)

  test "each configurable maps to its CMake switch":
    let none = fastfetchCacheVars(false, false, false, false, false, false)
    for entry in ["ENABLE_DBUS=OFF", "ENABLE_WAYLAND=OFF", "ENABLE_DRM=OFF",
                  "ENABLE_GIO=OFF", "ENABLE_SQLITE3=OFF",
                  "BUILD_FLASHFETCH=OFF"]:
      check entry in none
    let all = fastfetchCacheVars(true, true, true, true, true, true)
    for entry in ["ENABLE_DBUS=ON", "ENABLE_WAYLAND=ON", "ENABLE_DRM=ON",
                  "ENABLE_GIO=ON", "ENABLE_SQLITE3=ON",
                  "BUILD_FLASHFETCH=ON"]:
      check entry in all

  test "configures a release build with Ninja and the default features":
    resetBuildActionRegistry()
    buildFastfetchSourcePackage()
    let actions = cmakeConfigureActions()
    check actions.len == 1
    let cacheVars = actions[0].argByName("cacheVars").encodedValues()
    for entry in FastfetchFixedCacheVars:
      check cacheVars.anyIt(it.endsWith(entry))
    for entry in ["ENABLE_DBUS=ON", "ENABLE_WAYLAND=ON", "ENABLE_DRM=ON",
                  "ENABLE_GIO=ON", "ENABLE_SQLITE3=ON",
                  "BUILD_FLASHFETCH=OFF"]:
      check cacheVars.anyIt(it.endsWith(entry))
    check actions[0].argByName("generator").encodedValues() == @["Ninja"]
    # The embedded ID tables would download pci.ids during configure.
    check cacheVars.anyIt(it.endsWith("ENABLE_EMBEDDED_PCIIDS=OFF"))

  test "publishes the fastfetch executable":
    let artifacts = registeredArtifacts("fastfetchSource")
    check artifacts.mapIt(it.artifactName) == @["fastfetch"]
    check artifacts[0].packageName == "fastfetchSource"
    check artifacts[0].kind == dakExecutable
