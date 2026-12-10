## Contract tests for the snooze source recipe: the release pin, the
## dependency interface, the Makefile invocation and the published command.
## They inspect the registered graph; they do not build the package.

import std/[algorithm, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro as snoozeRecipe
import ../../interfaces/snooze/repro as snoozeInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc executables(packageName: string): seq[string] =
  for artifact in registeredArtifacts(packageName):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result.sort()

suite "snoozeSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("snoozeSource")
    check spec.url == SnoozeSourceUrl
    check spec.hashHex == SnoozeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("snoozeSource")
    check versions.len == 1
    check versions[0].version == SnoozeVersion
    check versions[0].sourceRevision == SnoozeSourceRevision
    check versions[0].sourceUrl == SnoozeSourceUrl
    check versions[0].sourceRepository == SnoozeSourceRepository

  test "needs a C toolchain and no libraries":
    check registeredAuthoredNativeBuildDeps("snoozeSource") ==
      @SnoozeNativeBuildDeps
    check registeredBuildDeps("snoozeSource").len == 0
    check registeredRuntimeDeps("snoozeSource").len == 0

  test "drives the upstream Makefile with the catalog prefix":
    resetBuildActionRegistry()
    buildSnoozeSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in SnoozeMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      let argv = action.argValues("argv")
      check not argv.anyIt("/configure " in it)

  test "publishes the snooze command of the canonical interface":
    check executables("snoozeSource") == @["snooze"]
    check executables("snooze") == executables("snoozeSource")
