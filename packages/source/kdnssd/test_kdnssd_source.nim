## Contract tests for the kdnssd source recipe: the pinned release, the
## declared dependency interface, the CMake configuration and the artifact.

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
  buildKdnssdSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "kdnssdSource source recipe":
  test "pins the KDE Frameworks 6.10.0 release tarball":
    let spec = registeredFetchSpec("kdnssdSource")
    check spec.url == KdnssdSourceUrl
    check spec.url.endsWith("/kdnssd-" & KdnssdVersion & ".tar.xz")
    check spec.hashHex == KdnssdSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("kdnssdSource")
    check versions.len == 1
    check versions[0].version == KdnssdVersion
    check versions[0].sourceRevision == "v" & KdnssdVersion
    check versions[0].sourceUrl == KdnssdSourceUrl
    check versions[0].sourceRepository == KdnssdSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("kdnssdSource") ==
      @KdnssdNativeBuildDeps
    let deps = registeredBuildDeps("kdnssdSource")
    for dep in KdnssdBuildDeps:
      check dep in deps

  test "builds the stub backend whatever the build machine has":
    let cacheVars = configureCacheVars()
    for option in KdnssdCmakeOptions:
      check option in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_Avahi=ON" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_DNSSD=ON" in cacheVars

  test "publishes the shared library":
    let artifacts = registeredArtifacts("kdnssdSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kdnssdSource"
    check artifacts[0].artifactName == "libKF6DNSSD"
    check artifacts[0].kind == dakLibrary
