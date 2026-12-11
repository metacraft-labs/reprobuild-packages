## Interface and graph-shape tests for the sord source recipe.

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
  buildSordSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "sordSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sordSource")
    check spec.url == SordSourceUrl
    check spec.url == "https://download.drobilla.net/sord-0.16.22.tar.xz"
    check spec.hashHex == SordSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sordSource")
    check versions.len == 1
    check versions[0].version == SordVersion
    check versions[0].sourceRevision == "v" & SordVersion
    check versions[0].sourceUrl == SordSourceUrl
    check versions[0].sourceRepository == SordSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sordSource") ==
      @SordNativeBuildDeps
    check registeredBuildDeps("sordSource") == @SordBuildDeps
    check registeredRuntimeDeps("sordSource") == @SordBuildDeps

  test "the tools configurable is registered and defaults to on":
    check SordToolsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](SordToolsConfigKey)

  test "the default build has the tools and no docs, tests or fallbacks":
    let options = setupOptions()
    for option in SordConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check "tools=enabled" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "turning the tools off reaches the Meson options":
    setConfigurable[bool](SordToolsConfigKey, false)
    try:
      let options = setupOptions()
      check "tools=disabled" in options
      check "tools=enabled" notin options
    finally:
      resetConfigurable(SordToolsConfigKey)
    check "tools=enabled" in setupOptions()

  test "publishes the library and the tools":
    let artifacts = registeredArtifacts("sordSource")
    check artifacts.mapIt(it.artifactName) == @["libSord", "sordi", "sord_validate"]
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
      check artifact.packageName == "sordSource"

  test "meets the version matrix sord's meson.build requires":
    let deps = registeredBuildDeps("sordSource")
    check "zix >=0.4.0" in deps
    check "serd >=0.30.10" in deps
    check "pcre2 >=10" in deps

  test "the build harvests the tools only when they are built":
    check sordToolArtifacts(true) == @["sordi", "sord_validate"]
    check sordToolArtifacts(false).len == 0
    check sordRequestedToolArtifacts() == @["sordi", "sord_validate"]
    setConfigurable[bool](SordToolsConfigKey, false)
    try:
      check sordRequestedToolArtifacts().len == 0
      check "tools=disabled" in setupOptions()
    finally:
      resetConfigurable(SordToolsConfigKey)
    check sordRequestedToolArtifacts() == @["sordi", "sord_validate"]
