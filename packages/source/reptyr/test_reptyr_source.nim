## Interface and graph-shape tests for the reptyr source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "reptyrSource source recipe":
  test "pins the release archive Debian records":
    let spec = registeredFetchSpec("reptyrSource")
    check spec.url == ReptyrSourceUrl
    check spec.url.startsWith("https://deb.debian.org/debian/pool/main/r/reptyr/")
    check spec.url.endsWith(".orig.tar.gz")
    check spec.hashHex == ReptyrSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("reptyrSource")
    check versions.len == 1
    check versions[0].version == ReptyrVersion
    check versions[0].sourceRevision == ReptyrSourceRevision
    check versions[0].sourceUrl == ReptyrSourceUrl
    check versions[0].sourceRepository == ReptyrSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("reptyrSource") ==
      @ReptyrNativeBuildDeps
    check registeredBuildDeps("reptyrSource").len == 0
    check registeredRuntimeDeps("reptyrSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildReptyrSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in ReptyrMakeVars:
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

  test "publishes the reptyr command":
    let artifacts = registeredArtifacts("reptyrSource")
    check artifacts.mapIt(it.artifactName) == @["reptyr"]
    check artifacts[0].packageName == "reptyrSource"
    check artifacts[0].kind == dakExecutable
