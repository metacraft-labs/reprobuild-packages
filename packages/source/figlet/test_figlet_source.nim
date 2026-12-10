## Interface and graph-shape tests for the figlet source recipe.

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

suite "figletSource source recipe":
  test "pins Debian's copy of the release tarball":
    let spec = registeredFetchSpec("figletSource")
    check spec.url == FigletSourceUrl
    check spec.url.endsWith("/figlet_" & FigletVersion & ".orig.tar.gz")
    check spec.hashHex == FigletSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("figletSource")
    check versions.len == 1
    check versions[0].version == FigletVersion
    check versions[0].sourceRevision == FigletVersion
    check versions[0].sourceUrl == FigletSourceUrl
    check versions[0].sourceRepository == FigletSourceRepository

  test "needs only a C toolchain":
    check registeredAuthoredNativeBuildDeps("figletSource") ==
      @FigletNativeBuildDeps
    check registeredBuildDeps("figletSource").len == 0
    check registeredRuntimeDeps("figletSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildFigletSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in FigletMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes figlet and its helper programs":
    let artifacts = registeredArtifacts("figletSource")
    check artifacts.mapIt(it.artifactName) == @FigletExecutables
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "figletSource"
