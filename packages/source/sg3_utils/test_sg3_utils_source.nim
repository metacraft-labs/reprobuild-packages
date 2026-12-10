## Interface and graph-shape tests for the sg3_utils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "sg3UtilsSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sg3UtilsSource")
    check spec.url == Sg3UtilsSourceUrl
    check spec.url == "http://sg.danny.cz/sg/p/sg3_utils-1.49.tgz"
    check spec.hashHex == Sg3UtilsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sg3UtilsSource")
    check versions.len == 1
    check versions[0].version == Sg3UtilsVersion
    check versions[0].sourceRevision == "release-" & Sg3UtilsVersion
    check versions[0].sourceUrl == Sg3UtilsSourceUrl
    check versions[0].sourceRepository == Sg3UtilsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sg3UtilsSource") ==
      @Sg3UtilsNativeBuildDeps
    check registeredBuildDeps("sg3UtilsSource").len == 0
    check registeredRuntimeDeps("sg3UtilsSource") == @Sg3UtilsRuntimeDeps

  test "regenerates configure, then runs the default configure":
    # The tarball ships `configure.ac` only, as Nixpkgs' autoreconfHook
    # assumes; a configure without the regeneration would not exist.
    resetBuildActionRegistry()
    buildSg3UtilsSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check "autoreconf -fi" in script
    check script.find("autoreconf -fi") < script.find("../src/configure ")
    check script.endsWith(
      "../src/configure --prefix=/usr && : > .repro-configure.stamp")
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes libsgutils2 and the main inquiry tools":
    let artifacts = registeredArtifacts("sg3UtilsSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libsgutils2"] & @Sg3UtilsExecutables
    for artifact in artifacts:
      check artifact.packageName == "sg3UtilsSource"
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
