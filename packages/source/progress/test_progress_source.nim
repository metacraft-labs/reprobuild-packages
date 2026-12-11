## Interface and graph-shape tests for the progress source recipe.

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

suite "progressSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("progressSource")
    check spec.url == ProgressSourceUrl
    check spec.url.startsWith(ProgressSourceRepository & "/archive/refs/tags/")
    check spec.hashHex == ProgressSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("progressSource")
    check versions.len == 1
    check versions[0].version == ProgressVersion
    check versions[0].sourceRevision == ProgressSourceRevision
    check versions[0].sourceUrl == ProgressSourceUrl
    check versions[0].sourceRepository == ProgressSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("progressSource") ==
      @ProgressNativeBuildDeps
    check registeredBuildDeps("progressSource") == @ProgressBuildDeps
    check registeredRuntimeDeps("progressSource") == @ProgressBuildDeps

  test "the only source change links ncurses without pkg-config":
    check ProgressSourcePatches.len == 1
    let patch = ProgressSourcePatches[0]
    check patch.startsWith("sed -i ")
    check patch.endsWith(" ./src/Makefile")
    check "-e '/^ *ifeq (, $(shell /,/^ *endif$/d'" in patch
    check "-e 's/$(shell $(PKG_CONFIG) ncursesw --libs)/$(NCURSES_LIBS)/'" in
      patch
    check "NCURSES_LIBS=-lncursesw -ltinfow" in ProgressMakeVars
    check "pkg-config" notin ProgressNativeBuildDeps

  test "applies that change before the build copies the tree":
    resetBuildActionRegistry()
    buildProgressSourcePackage()
    var scripts: seq[string]
    for action in registeredBuildActions():
      for arg in action.call.arguments:
        if ProgressSourcePatches[0] in arg.encodedValue:
          scripts.add(arg.encodedValue)
    check scripts.len == 1
    for script in scripts:
      check "cp -aL " in script
      check script.find(ProgressSourcePatches[0]) < script.find("cp -aL ")

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildProgressSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in ProgressMakeVars:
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

  test "publishes the progress command":
    let artifacts = registeredArtifacts("progressSource")
    check artifacts.mapIt(it.artifactName) == @["progress"]
    check artifacts[0].packageName == "progressSource"
    check artifacts[0].kind == dakExecutable
