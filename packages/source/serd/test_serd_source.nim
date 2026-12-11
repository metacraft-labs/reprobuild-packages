## Interface and graph-shape tests for the serd source recipe.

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

proc setupOptions(): seq[string] =
  ## Builds the package again for the configurables as currently set. The
  ## target exports are reset too, or the second build's targets collide
  ## with the first one's.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildSerdSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "serdSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("serdSource")
    check spec.url == SerdSourceUrl
    check spec.url == "https://download.drobilla.net/serd-0.32.10.tar.xz"
    check spec.hashHex == SerdSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("serdSource")
    check versions.len == 1
    check versions[0].version == SerdVersion
    check versions[0].sourceRevision == "v" & SerdVersion
    check versions[0].sourceUrl == SerdSourceUrl
    check versions[0].sourceRepository == SerdSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("serdSource") ==
      @SerdNativeBuildDeps
    check registeredBuildDeps("serdSource") == newSeq[string]()
    check registeredRuntimeDeps("serdSource") == newSeq[string]()

  test "the tools configurable is registered and defaults to on":
    check SerdToolsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](SerdToolsConfigKey)

  test "the default build has the tools and no docs, tests or fallbacks":
    let options = setupOptions()
    for option in SerdConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check "tools=enabled" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "turning the tools off reaches the Meson options":
    setConfigurable[bool](SerdToolsConfigKey, false)
    try:
      let options = setupOptions()
      check "tools=disabled" in options
      check "tools=enabled" notin options
    finally:
      resetConfigurable(SerdToolsConfigKey)
    check "tools=enabled" in setupOptions()

  test "publishes the library and the tools":
    let artifacts = registeredArtifacts("serdSource")
    check artifacts.mapIt(it.artifactName) == @["libSerd", "serdi"]
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
      check artifact.packageName == "serdSource"

  test "the build harvests the tools only when they are built":
    check serdToolArtifacts(true) == @["serdi"]
    check serdToolArtifacts(false).len == 0
    check serdRequestedToolArtifacts() == @["serdi"]
    setConfigurable[bool](SerdToolsConfigKey, false)
    try:
      check serdRequestedToolArtifacts().len == 0
      check "tools=disabled" in setupOptions()
    finally:
      resetConfigurable(SerdToolsConfigKey)
    check serdRequestedToolArtifacts() == @["serdi"]
