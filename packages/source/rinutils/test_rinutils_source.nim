## Contract tests for the rinutils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/rinutils/repro as rinutilsInterface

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

suite "rinutilsSource source recipe":
  test "pins the upstream 0.10.3 release asset":
    let spec = registeredFetchSpec("rinutilsSource")
    check spec.kind == dfkTarball
    check spec.url == RinutilsSourceUrl
    check spec.url ==
      "https://github.com/shlomif/rinutils/releases/download/0.10.3/" &
        "rinutils-0.10.3.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == RinutilsSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("rinutilsSource")
    check versions.len == 1
    check versions[0].version == RinutilsVersion
    check versions[0].sourceRevision == RinutilsVersion
    check versions[0].sourceUrl == RinutilsSourceUrl
    check versions[0].sourceRepository == RinutilsRepository

  test "declares the CMake toolchain and no library dependency":
    check registeredAuthoredNativeBuildDeps("rinutilsSource") ==
      @RinutilsNativeBuildDeps
    check registeredBuildDeps("rinutilsSource").len == 0
    check registeredRuntimeDeps("rinutilsSource").len == 0

  test "configures a host-independent install without the test suite":
    resetBuildActionRegistry()
    buildRinutilsSourcePackage()
    let configures = cmakeConfigureActions()
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in RinutilsCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check not cacheVars.anyIt(it.contains("WITH_TEST_SUITE=ON"))

  test "is header-only on both sides of the interface":
    check registeredArtifacts("rinutilsSource").len == 0
    discard rinutilsInterface.rinutils
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "rinutils":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.len == 0
    check found
