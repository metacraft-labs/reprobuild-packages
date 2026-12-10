## Contract tests for the Timewarrior source recipe: the pinned release, the
## dependency interface and the CMake graph.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionText(action: BuildActionDef): string =
  for arg in action.call.arguments:
    result.add(arg.encodedValue.replace('\x1f', ' '))
    result.add(' ')

suite "timewarriorSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("timewarriorSource")
    check spec.url == TimewarriorSourceUrl
    check spec.url.startsWith(TimewarriorSourceRepository &
      "/releases/download/v" & TimewarriorVersion & "/")
    check spec.hashHex == TimewarriorSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("timewarriorSource")
    check versions.len == 1
    check versions[0].version == TimewarriorVersion
    check versions[0].sourceRevision == "v" & TimewarriorVersion
    check versions[0].sourceUrl == TimewarriorSourceUrl
    check versions[0].sourceRepository == TimewarriorSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("timewarriorSource") ==
      @TimewarriorNativeBuildDeps
    check registeredBuildDeps("timewarriorSource").len == 0
    check registeredRuntimeDeps("timewarriorSource").len == 0

  test "drives upstream's CMake project with Ninja":
    resetBuildActionRegistry()
    buildTimewarriorSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.call.packageName != "cmake":
        continue
      let text = action.actionText()
      if "-G" in text or "Ninja" in text:
        inc configures
        for option in TimewarriorCmakeOptions:
          check option in text
    check configures == 1

  test "publishes the timew executable":
    let artifacts = registeredArtifacts("timewarriorSource")
    check artifacts.mapIt(it.artifactName) == @["timew"]
    check artifacts[0].kind == dakExecutable
