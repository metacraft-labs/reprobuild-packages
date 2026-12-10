## Interface and graph-shape tests for the ipcalc source recipe.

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

proc setupOptions(): seq[string] =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildIpcalcSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nodownload"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "ipcalcSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("ipcalcSource")
    check spec.url == IpcalcSourceUrl
    check spec.url == "https://gitlab.com/api/v4/projects/ipcalc%2Fipcalc/" &
      "packages/generic/ipcalc/1.2.1/ipcalc-1.2.1.tar.xz"
    check spec.hashHex == IpcalcSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ipcalcSource")
    check versions.len == 1
    check versions[0].version == IpcalcVersion
    check versions[0].sourceRevision == IpcalcVersion
    check versions[0].sourceUrl == IpcalcSourceUrl
    check versions[0].sourceRepository == IpcalcSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ipcalcSource") ==
      @IpcalcNativeBuildDeps
    check registeredBuildDeps("ipcalcSource") == newSeq[string]()
    check registeredRuntimeDeps("ipcalcSource") == newSeq[string]()

  test "builds without geo-information or its run-time loader":
    let options = setupOptions()
    check "use_maxminddb=disabled" in options
    check "use_runtime_linking=disabled" in options
    check options.allIt(not it.startsWith("use_geoip"))
    check "libdir=lib" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "publishes ipcalc":
    let artifacts = registeredArtifacts("ipcalcSource")
    check artifacts.mapIt(it.artifactName) == @["ipcalc"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "ipcalcSource"
