## Interface and graph-shape tests for the sratom source recipe.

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

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

suite "sratomSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sratomSource")
    check spec.url == SratomSourceUrl
    check spec.url == "https://download.drobilla.net/sratom-0.6.22.tar.xz"
    check spec.hashHex == SratomSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sratomSource")
    check versions.len == 1
    check versions[0].version == SratomVersion
    check versions[0].sourceRevision == "v" & SratomVersion
    check versions[0].sourceUrl == SratomSourceUrl
    check versions[0].sourceRepository == SratomSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sratomSource") ==
      @SratomNativeBuildDeps
    check registeredBuildDeps("sratomSource") == @SratomBuildDeps
    check registeredRuntimeDeps("sratomSource") == @SratomBuildDeps

  test "meets the minimum versions sratom's meson.build requires":
    let deps = registeredBuildDeps("sratomSource")
    check "lv2 >=1.18.4" in deps
    check "serd >=0.30.10" in deps
    check "sord >=0.16.16" in deps

  test "configures Meson without docs, tests or subproject fallbacks":
    resetBuildActionRegistry()
    buildSratomSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in SratomConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("sratomSource")
    check artifacts.mapIt(it.artifactName) == @["libSratom"]
    check artifacts[0].packageName == "sratomSource"
    check artifacts[0].kind == dakLibrary
