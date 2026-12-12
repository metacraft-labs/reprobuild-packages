## Contract tests for the mg source recipe and its canonical interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/mg/repro as mgInterface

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

suite "mgSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("mgSource")
    check spec.url == MgSourceUrl
    check spec.url ==
      "https://github.com/hboetes/mg/archive/refs/tags/20260719.tar.gz"
    check spec.hashHex == MgSourceHash
    check spec.hashHex ==
      "8ca736b1e57d9681e7921d37b9cf0282e3098e2929ed37384400c78dae54762d"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mgSource")
    check versions.len == 1
    check versions[0].version == MgVersion
    check versions[0].sourceRevision == MgVersion
    check versions[0].sourceUrl == MgSourceUrl
    check versions[0].sourceRepository == MgSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("mgSource") == @MgNativeBuildDeps
    check registeredBuildDeps("mgSource") == @MgBuildDeps
    check registeredRuntimeDeps("mgSource") == @MgBuildDeps

  test "drives the upstream GNUmakefile without a configure step":
    resetBuildActionRegistry()
    buildMgSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in MgMakeVars:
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

  test "links terminfo alone, as Debian does":
    resetBuildActionRegistry()
    buildMgSourcePackage()
    var makes = 0
    for action in registeredBuildActions():
      if action.call.packageName == "make":
        check "CURSES_LIBS=-ltinfow" in action.argByName("vars").encodedValues()
        inc makes
    check makes == 2

  test "declares GNUmakefile as the configure step's output":
    resetBuildActionRegistry()
    buildMgSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        check "build/GNUmakefile" in action.outputs
        check "build/Makefile" notin action.outputs
        inc configures
    check configures == 1

  test "publishes the editor":
    let artifacts = registeredArtifacts("mgSource")
    check artifacts.mapIt(it.artifactName) == @["mg"]
    check artifacts[0].packageName == "mgSource"
    check artifacts[0].kind == dakExecutable

suite "mg interface":
  test "is declared once, with no prebuilt realization":
    let hits = registeredPackages().filterIt(it.packageName == "mg")
    check hits.len == 1
    check hits[0].tarballProvisioning.len == 0
