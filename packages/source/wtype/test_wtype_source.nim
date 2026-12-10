## Interface and graph-shape tests for the wtype source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

suite "wtypeSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("wtypeSource")
    check spec.url == WtypeSourceUrl
    check spec.url.startsWith(WtypeSourceRepository & "/archive/refs/tags/v")
    check spec.hashHex == WtypeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("wtypeSource")
    check versions.len == 1
    check versions[0].version == WtypeVersion
    check versions[0].sourceRevision == "v" & WtypeVersion
    check versions[0].sourceUrl == WtypeSourceUrl
    check versions[0].sourceRepository == WtypeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("wtypeSource") ==
      @WtypeNativeBuildDeps
    check registeredBuildDeps("wtypeSource") == @WtypeBuildDeps
    check registeredRuntimeDeps("wtypeSource") == @WtypeBuildDeps
    # The version string must not come from an enclosing git checkout.
    check "git" notin registeredAuthoredNativeBuildDeps("wtypeSource")
    # Upstream states no version floor for either library.
    check registeredBuildDeps("wtypeSource") == @["wayland", "libxkbcommon"]

  test "configures Meson without subproject fallbacks":
    resetBuildActionRegistry()
    buildWtypeSourcePackage()
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "publishes the wtype executable":
    let artifacts = registeredArtifacts("wtypeSource")
    check artifacts.mapIt(it.artifactName) == @["wtype"]
    check artifacts[0].packageName == "wtypeSource"
    check artifacts[0].kind == dakExecutable
