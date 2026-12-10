## Interface and graph-shape tests for the hidapi source recipe.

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

proc findCmakeConfigureAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action
  raise newException(ValueError, "cmake configure action not found")

suite "hidapiSource source recipe":
  test "pins the release archive Debian publishes":
    let spec = registeredFetchSpec("hidapiSource")
    check spec.url == HidapiSourceUrl
    check spec.url ==
      "https://deb.debian.org/debian/pool/main/h/hidapi/" &
        "hidapi_0.15.0.orig.tar.gz"
    check spec.hashHex == HidapiSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("hidapiSource")
    check versions.len == 1
    check versions[0].version == HidapiVersion
    check versions[0].sourceRevision == "hidapi-0.15.0"
    check versions[0].sourceUrl == HidapiSourceUrl
    check versions[0].sourceRepository == HidapiSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("hidapiSource") ==
      @HidapiNativeBuildDeps
    check registeredBuildDeps("hidapiSource") == @HidapiBuildDeps
    check registeredRuntimeDeps("hidapiSource") == @HidapiBuildDeps

  test "builds both Linux backends as shared libraries, without hidtest":
    resetBuildActionRegistry()
    buildHidapiSourcePackage()
    let configure = findCmakeConfigureAction()
    let cacheVars = configure.argByName("cacheVars").encodedValues()
    for value in HidapiCacheVars:
      check value in cacheVars
    check "HIDAPI_WITH_HIDRAW=ON" in cacheVars
    check "HIDAPI_WITH_LIBUSB=ON" in cacheVars
    check "BUILD_SHARED_LIBS=ON" in cacheVars
    check "HIDAPI_BUILD_HIDTEST=OFF" in cacheVars
    check "CMAKE_INSTALL_LIBDIR=lib" in cacheVars
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "publishes both libraries":
    let artifacts = registeredArtifacts("hidapiSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libhidapi-hidraw", "libhidapi-libusb"]
    for artifact in artifacts:
      check artifact.packageName == "hidapiSource"
      check artifact.kind == dakLibrary
