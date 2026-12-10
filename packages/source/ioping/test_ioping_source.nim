## Interface and graph-shape tests for the ioping source recipe.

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

proc copyScript(): string =
  ## The configure edge of a Makefile-only build only copies the tree.
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      continue
    for arg in action.call.arguments:
      if arg.name == "argv":
        let argv = arg.encodedValues()
        if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
            "cp -aL src/. build/" in argv[2]:
          return argv[2]
  raise newException(ValueError, "copy action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "iopingSource source recipe":
  test "pins the v1.3 tag archive by content":
    let spec = registeredFetchSpec("iopingSource")
    check spec.url == IopingSourceUrl
    check spec.url.startsWith("https://src.fedoraproject.org/repo/pkgs/ioping/")
    check spec.url.endsWith("/ioping-" & IopingVersion & ".tar.gz")
    check spec.hashHex == IopingSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("iopingSource")
    check versions.len == 1
    check versions[0].version == IopingVersion
    check versions[0].sourceRevision == "v" & IopingVersion
    check versions[0].sourceUrl == IopingSourceUrl
    check versions[0].sourceRepository == IopingSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("iopingSource") ==
      @IopingNativeBuildDeps
    check registeredBuildDeps("iopingSource").len == 0
    check registeredRuntimeDeps("iopingSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildIopingSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check vars.filterIt(it.startsWith("PREFIX=")) == @IopingMakeVars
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
    check "configure " notin copyScript()

  test "publishes the ioping command":
    let artifacts = registeredArtifacts("iopingSource")
    check artifacts.mapIt(it.artifactName) == @["ioping"]
    check artifacts[0].packageName == "iopingSource"
    check artifacts[0].kind == dakExecutable
