## Interface and graph-shape tests for the sipcalc source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildSipcalcSourcePackage()
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "sipcalcSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sipcalcSource")
    check spec.url == SipcalcSourceUrl
    check spec.url ==
      "https://www.routemeister.net/projects/sipcalc/files/sipcalc-1.1.6.tar.gz"
    check spec.hashHex == SipcalcSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sipcalcSource")
    check versions.len == 1
    check versions[0].version == SipcalcVersion
    check versions[0].sourceRevision == SipcalcVersion
    check versions[0].sourceUrl == SipcalcSourceUrl
    check versions[0].sourceRepository == SipcalcSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sipcalcSource") ==
      @SipcalcNativeBuildDeps
    check registeredBuildDeps("sipcalcSource") == newSeq[string]()
    check registeredRuntimeDeps("sipcalcSource") == newSeq[string]()

  test "configures with the host's /usr/local probes turned off first":
    let command = configureCommand()
    check ("../src/configure --prefix=/usr " &
      "--disable-dependency-tracking ") in command
    # The patch runs before configure, and fails the action when a probe
    # survives it.
    for patch in SipcalcSourcePatches:
      check patch in command
      check command.find(patch) < command.find("../src/configure ")
    check "/usr/local/include;$|if false;|" in SipcalcSourcePatches[0]
    check "/usr/local/lib;$|if false;|" in SipcalcSourcePatches[0]
    check "exit 1" in SipcalcSourcePatches[1]
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes sipcalc":
    let artifacts = registeredArtifacts("sipcalcSource")
    check artifacts.mapIt(it.artifactName) == @["sipcalc"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "sipcalcSource"
