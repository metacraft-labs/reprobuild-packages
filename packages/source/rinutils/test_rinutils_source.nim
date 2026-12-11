## Contract tests for the rinutils source recipe: the pinned release, the
## declared dependency interface, the CMake configuration, the source patch
## and the absence of compiled artifacts.

import std/[strutils, unittest]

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

proc configureCacheVars(): seq[string] =
  resetBuildActionRegistry()
  buildRinutilsSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "rinutilsSource source recipe":
  test "pins the 0.10.3 release asset":
    let spec = registeredFetchSpec("rinutilsSource")
    check spec.url == RinutilsSourceUrl
    check spec.url.endsWith("/" & RinutilsVersion & "/rinutils-" &
      RinutilsVersion & ".tar.xz")
    check spec.hashHex == RinutilsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("rinutilsSource")
    check versions.len == 1
    check versions[0].version == RinutilsVersion
    check versions[0].sourceRevision == RinutilsVersion
    check versions[0].sourceUrl == RinutilsSourceUrl
    check versions[0].sourceRepository == RinutilsSourceRepository

  test "declares the toolchain, Perl included, and no library":
    check registeredAuthoredNativeBuildDeps("rinutilsSource") ==
      @RinutilsNativeBuildDeps
    check registeredBuildDeps("rinutilsSource").len == 0
    check registeredRuntimeDeps("rinutilsSource").len == 0

  test "configures without the test suite and installs under lib":
    let cacheVars = configureCacheVars()
    for option in RinutilsCmakeOptions:
      check option in cacheVars
    check "WITH_TEST_SUITE=OFF" in cacheVars
    check "CMAKE_INSTALL_LIBDIR=lib" in cacheVars

  test "configures the RPM spec file into the build tree":
    check RinutilsSrcPatches.len == 1
    let patch = RinutilsSrcPatches[0]
    check patch.startsWith("sed -i 's|^")
    check patch.endsWith("|' src/CMakeLists.txt")
    check r"\${CMAKE_CURRENT_SOURCE_DIR}/\${CPACK_PACKAGE_NAME}\.spec$|" in
      patch
    check r"|\1${CMAKE_CURRENT_BINARY_DIR}/${CPACK_PACKAGE_NAME}.spec|" in
      patch

  test "registers no compiled artifact (header-only)":
    check registeredArtifacts("rinutilsSource").len == 0
