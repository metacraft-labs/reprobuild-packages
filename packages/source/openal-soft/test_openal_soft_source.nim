## Interface and graph-shape tests for the OpenAL Soft source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/openal-soft/repro" as openalSoftInterface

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

proc cmakeActions(subcommand: string): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == subcommand:
      result.add(action)

proc defaultCacheVars(): seq[string] =
  resetBuildActionRegistry()
  buildOpenalSoftSourcePackage()
  let configures = cmakeActions("configure")
  check configures.len == 1
  check configures[0].argByName("generator").encodedValue == "Ninja"
  configures[0].argByName("cacheVars").encodedValues()

suite "openalSoftSource source recipe":
  test "pins upstream's release archive":
    let spec = registeredFetchSpec("openalSoftSource")
    check spec.url == OpenalSoftSourceUrl
    check spec.url ==
      "https://openal-soft.org/openal-releases/openal-soft-1.25.2.tar.bz2"
    check spec.hashHex == OpenalSoftSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("openalSoftSource")
    check versions.len == 1
    check versions[0].version == OpenalSoftVersion
    check versions[0].sourceRevision == OpenalSoftVersion
    check versions[0].sourceRepository == OpenalSoftSourceRepository

  test "the canonical interface names the same release and library":
    discard openalSoftInterface.openal_soft
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "openal-soft":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["openal"]
        check pkg.libraries[0].kind == lkShared
        let versions = registeredVersions("openal-soft")
        check versions.len == 1
        check versions[0].version == OpenalSoftVersion
        check versions[0].sourceRepository == OpenalSoftSourceRepository
    check found

  test "links the catalog's ALSA":
    check registeredAuthoredNativeBuildDeps("openalSoftSource") ==
      @OpenalSoftNativeBuildDeps
    check registeredBuildDeps("openalSoftSource") == @OpenalSoftBuildDeps
    check registeredRuntimeDeps("openalSoftSource") == @OpenalSoftRuntimeDeps

  test "mirrors Nixpkgs' ALSA support with its default":
    check readConfigurable[bool]("package.openalSoftSource.alsa") == true
    check openalSoftBackendOptions(true) ==
      @["ALSOFT_BACKEND_ALSA=ON", "ALSOFT_REQUIRE_ALSA=ON"]
    check openalSoftBackendOptions(false) ==
      @["ALSOFT_BACKEND_ALSA=OFF", "ALSOFT_REQUIRE_ALSA=OFF"]

  test "requires its backend and never falls back to the host":
    let cacheVars = defaultCacheVars()
    for option in OpenalSoftCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("ALSOFT_REQUIRE_ALSA=ON"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_BACKEND_ALSA=ON"))
    # Linked, not dlopen()ed by soname at run time.
    check cacheVars.anyIt(it.endsWith("ALSOFT_DLOPEN=OFF"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    # Every other backend is named off rather than auto-detected.
    for backend in ["PULSEAUDIO", "PIPEWIRE", "JACK", "PORTAUDIO", "OSS",
        "SNDIO", "SOLARIS", "COREAUDIO", "OPENSL", "OBOE", "SDL2", "SDL3"]:
      check cacheVars.anyIt(it.endsWith("ALSOFT_BACKEND_" & backend & "=OFF"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_RTKIT=OFF"))
    # Optional probes that would let a host library change the build.
    for package in ["SDL3", "MySOFA", "SndFile", "FFmpeg", "Git"]:
      check cacheVars.anyIt(it.endsWith(
        "CMAKE_DISABLE_FIND_PACKAGE_" & package & "=ON"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_NO_CONFIG_UTIL=ON"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_EXAMPLES=OFF"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_TESTS=OFF"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_ENABLE_MODULES=OFF"))
    check cacheVars.anyIt(it.endsWith("ALSOFT_UPDATE_BUILD_VERSION=OFF"))

  test "publishes the library alone":
    let artifacts = registeredArtifacts("openalSoftSource")
    check artifacts.mapIt(it.artifactName) == @["openal"]
