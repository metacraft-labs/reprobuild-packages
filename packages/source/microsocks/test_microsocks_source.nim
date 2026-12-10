## Interface and graph-shape tests for the microsocks source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/microsocks/repro as microsocksInterface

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "microsocksSource source recipe":
  test "pins the upstream 1.0.5 release tarball":
    let spec = registeredFetchSpec("microsocksSource")
    check spec.url == MicrosocksSourceUrl
    check spec.url.endsWith("/microsocks-1.0.5.tar.xz")
    check spec.hashHex == MicrosocksSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("microsocksSource")
    check versions.len == 1
    check versions[0].version == MicrosocksVersion
    check versions[0].sourceRevision == "v" & MicrosocksVersion
    check versions[0].sourceUrl == MicrosocksSourceUrl
    check versions[0].sourceRepository == MicrosocksSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("microsocksSource") ==
      @MicrosocksNativeBuildDeps
    check registeredBuildDeps("microsocksSource").len == 0
    check registeredRuntimeDeps("microsocksSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildMicrosocksSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in MicrosocksMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the server the interface declares":
    let artifacts = registeredArtifacts("microsocksSource")
    check artifacts.mapIt(it.artifactName) == @["microsocks"]
    check artifacts[0].packageName == "microsocksSource"
    check artifacts[0].kind == dakExecutable

    let declared = registeredArtifacts("microsocks")
    check declared.mapIt(it.artifactName) == @["microsocks"]
    check declared[0].kind == dakExecutable
