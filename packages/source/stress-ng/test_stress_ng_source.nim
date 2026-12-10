## Interface and graph-shape tests for the stress-ng source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc copyScript(): string =
  ## The configure edge of a Makefile-only build only copies the tree.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL src/. build/" in argv[2]:
      return argv[2]
  raise newException(ValueError, "copy action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "stressNgSource source recipe":
  test "pins the Debian copy of the upstream make dist tarball":
    let spec = registeredFetchSpec("stressNgSource")
    check spec.url == StressNgSourceUrl
    check spec.url.startsWith("https://snapshot.debian.org/archive/debian/")
    check spec.url.endsWith("/stress-ng_" & StressNgVersion & ".orig.tar.xz")
    check spec.hashHex == StressNgSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("stressNgSource")
    check versions.len == 1
    check versions[0].version == StressNgVersion
    check versions[0].sourceRevision == "V" & StressNgVersion
    check versions[0].sourceUrl == StressNgSourceUrl
    check versions[0].sourceRepository == StressNgSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("stressNgSource") ==
      @StressNgNativeBuildDeps
    check registeredBuildDeps("stressNgSource").len == 0
    check registeredRuntimeDeps("stressNgSource").len == 0

  test "empties every optional library probe on both make runs":
    resetBuildActionRegistry()
    buildStressNgSourcePackage()
    check "configure " notin copyScript()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in StressNgInstallVars:
        check value in vars
      for library in StressNgDisabledLibraries:
        check ("LIB_" & library & "=") in vars
      check vars.filterIt(it.startsWith("LIB_")).len ==
        StressNgDisabledLibraries.len
      check ("LC_ALL", "C") in action.env
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the stress-ng command":
    let artifacts = registeredArtifacts("stressNgSource")
    check artifacts.mapIt(it.artifactName) == @["stress-ng"]
    check artifacts[0].packageName == "stressNgSource"
    check artifacts[0].kind == dakExecutable
