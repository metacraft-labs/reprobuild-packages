## Interface and graph-shape tests for the suil source recipe.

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
  buildSuilSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "suilSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("suilSource")
    check spec.url == SuilSourceUrl
    check spec.url == "https://download.drobilla.net/suil-0.10.26.tar.xz"
    check spec.hashHex == SuilSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("suilSource")
    check versions.len == 1
    check versions[0].version == SuilVersion
    check versions[0].sourceRevision == "v" & SuilVersion
    check versions[0].sourceUrl == SuilSourceUrl
    check versions[0].sourceRepository == SuilSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("suilSource") ==
      @SuilNativeBuildDeps
    check registeredBuildDeps("suilSource") == @SuilBuildDeps
    check registeredRuntimeDeps("suilSource") == @SuilRuntimeDeps

  test "the toolkit configurables are registered and default to on":
    for key in [SuilGtk3ConfigKey, SuilQt6ConfigKey, SuilX11ConfigKey]:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)

  test "the default build has the GTK 3, Qt 6 and X11 modules only":
    let options = setupOptions()
    for option in SuilConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check "gtk3=enabled" in options
    check "qt6=enabled" in options
    check "x11=enabled" in options
    check "gtk2=disabled" in options
    check "qt5=disabled" in options
    check "docs=disabled" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "turning a toolkit off reaches the Meson options":
    setConfigurable[bool](SuilQt6ConfigKey, false)
    setConfigurable[bool](SuilGtk3ConfigKey, false)
    try:
      let options = setupOptions()
      check "qt6=disabled" in options
      check "gtk3=disabled" in options
      check "x11=enabled" in options
      for option in suilMesonOptions(false, false, true):
        check option in options
    finally:
      resetConfigurable(SuilQt6ConfigKey)
      resetConfigurable(SuilGtk3ConfigKey)
    check "qt6=enabled" in setupOptions()

  test "never declares GTK 2 or Qt 5":
    for dep in registeredBuildDeps("suilSource"):
      check not dep.startsWith("gtk2")
      check not dep.startsWith("qt5")

  test "publishes the shared library":
    let artifacts = registeredArtifacts("suilSource")
    check artifacts.mapIt(it.artifactName) == @["libSuil"]
    check artifacts[0].packageName == "suilSource"
    check artifacts[0].kind == dakLibrary
