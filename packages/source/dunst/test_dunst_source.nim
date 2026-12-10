## Interface and graph-shape tests for the dunst source recipe.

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

suite "dunstSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("dunstSource")
    check spec.url == DunstSourceUrl
    check spec.url.startsWith(DunstSourceRepository & "/archive/refs/tags/v")
    check spec.hashHex == DunstSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dunstSource")
    check versions.len == 1
    check versions[0].version == DunstVersion
    check versions[0].sourceRevision == "v" & DunstVersion
    check versions[0].sourceUrl == DunstSourceUrl
    check versions[0].sourceRepository == DunstSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dunstSource") ==
      @DunstNativeBuildDeps
    check registeredBuildDeps("dunstSource") == @DunstBuildDeps
    check registeredRuntimeDeps("dunstSource") == @DunstRuntimeDeps

  test "builds the Wayland daemon without dunstify or X11":
    # dunstify links libnotify and the X11 backend needs libXinerama and
    # libXScrnSaver; neither is declared.
    for dep in registeredBuildDeps("dunstSource"):
      check not dep.startsWith("libnotify")
      check not dep.startsWith("wayland >=")
      check not dep.startsWith("libx")
    check "DUNSTIFY=0" in DunstMakeVars
    check "X11=0" in DunstMakeVars
    check "WAYLAND=1" in DunstMakeVars
    check ("VERSION=" & DunstVersion) in DunstMakeVars

  test "installs the default dunstrc without the Makefile's probe":
    # Left to the probe, an existing dunstrc leaves `install-dunstrc`
    # undefined and `make install` fails.
    check "SYSCONF_FORCE_NEW=1" in DunstMakeVars

  test "removes the man page of the unbuilt dunstify":
    check "man1/dunstify.1" in DunstRemoveDunstifyManPage
    check DunstRemoveDunstifyManPage.startsWith("rm -f ")
    resetBuildActionRegistry()
    buildDunstSourcePackage()
    var found = false
    for action in registeredBuildActions():
      for arg in action.call.arguments:
        if DunstRemoveDunstifyManPage in arg.encodedValue:
          found = true
    check found

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildDunstSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in DunstMakeVars:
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

  test "publishes the dunst executable":
    let artifacts = registeredArtifacts("dunstSource")
    check artifacts.mapIt(it.artifactName) == @["dunst"]
    check artifacts[0].packageName == "dunstSource"
    check artifacts[0].kind == dakExecutable
