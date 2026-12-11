## Interface and graph-shape tests for the lilv source recipe.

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
  buildLilvSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "lilvSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lilvSource")
    check spec.url == LilvSourceUrl
    check spec.url == "https://download.drobilla.net/lilv-0.28.0.tar.xz"
    check spec.hashHex == LilvSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lilvSource")
    check versions.len == 1
    check versions[0].version == LilvVersion
    check versions[0].sourceRevision == "v" & LilvVersion
    check versions[0].sourceUrl == LilvSourceUrl
    check versions[0].sourceRepository == LilvSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lilvSource") ==
      @LilvNativeBuildDeps
    check registeredBuildDeps("lilvSource") == @LilvBuildDeps
    check registeredRuntimeDeps("lilvSource") == @LilvRuntimeDeps

  test "meets the version matrix lilv's meson.build requires":
    let deps = registeredBuildDeps("lilvSource")
    for dep in ["zix >=0.6.0", "serd >=0.30.10", "sord >=0.16.20",
                "lv2 >=1.18.2", "sratom >=0.6.10"]:
      check dep in deps

  test "the configurables are registered with nixpkgs' defaults":
    let keys = registeredConfigKeys()
    check LilvToolsConfigKey in keys
    check LilvPythonBindingsConfigKey in keys
    check LilvDefaultLv2PathConfigKey in keys
    check readConfigurable[bool](LilvToolsConfigKey)
    check readConfigurable[bool](LilvPythonBindingsConfigKey)
    check readConfigurable[string](LilvDefaultLv2PathConfigKey) ==
      LilvDefaultLv2Path

  test "the default build has tools, Python bindings and the search path":
    let options = setupOptions()
    for option in LilvConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check "tools=enabled" in options
    check "bindings_py=enabled" in options
    check "default_lv2_path=" & LilvDefaultLv2Path in options
    check options.filterIt(it.startsWith("dynmanifest")).len == 0

  test "overriding the configurables reaches the Meson options":
    setConfigurable[bool](LilvToolsConfigKey, false)
    setConfigurable[bool](LilvPythonBindingsConfigKey, false)
    setConfigurable[string](LilvDefaultLv2PathConfigKey, "/opt/lv2")
    try:
      let options = setupOptions()
      check "tools=disabled" in options
      check "bindings_py=disabled" in options
      check "default_lv2_path=/opt/lv2" in options
      for option in lilvMesonOptions(false, false, "/opt/lv2"):
        check option in options
    finally:
      resetConfigurable(LilvToolsConfigKey)
      resetConfigurable(LilvPythonBindingsConfigKey)
      resetConfigurable(LilvDefaultLv2PathConfigKey)
    check "tools=enabled" in setupOptions()

  test "publishes the library and the four tools":
    let artifacts = registeredArtifacts("lilvSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libLilv", "lv2ls", "lv2info", "lv2apply", "lv2bench"]
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
      check artifact.packageName == "lilvSource"

  test "byte-compiles lilv.py at install time with reproducible pyc files":
    discard setupOptions()
    var mesonEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "meson":
        continue
      inc mesonEdges
      check ("SOURCE_DATE_EPOCH", "315532800") in action.env
      check ("PYTHONNOUSERSITE", "1") in action.env
    check mesonEdges > 0
    for option in setupOptions():
      check not option.startsWith("python.bytecompile")

  test "the build harvests the tools only when they are built":
    check lilvToolArtifacts(true) == @["lv2ls", "lv2info", "lv2apply", "lv2bench"]
    check lilvToolArtifacts(false).len == 0
    check lilvRequestedToolArtifacts() == @["lv2ls", "lv2info", "lv2apply", "lv2bench"]
    setConfigurable[bool](LilvToolsConfigKey, false)
    try:
      check lilvRequestedToolArtifacts().len == 0
      check "tools=disabled" in setupOptions()
    finally:
      resetConfigurable(LilvToolsConfigKey)
    check lilvRequestedToolArtifacts() == @["lv2ls", "lv2info", "lv2apply", "lv2bench"]
