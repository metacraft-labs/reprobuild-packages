## Interface and graph-shape tests for the jalv source recipe.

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
  buildJalvSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      check action.argByName("wrapMode").encodedValue == "nofallback"
      check action.readOnlyRoots == @["./src"]
      return action.argByName("options").encodedValues()
  raise newException(ValueError, "meson setup action not found")

suite "jalvSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("jalvSource")
    check spec.url == JalvSourceUrl
    check spec.url == "https://download.drobilla.net/jalv-1.10.0.tar.xz"
    check spec.hashHex == JalvSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("jalvSource")
    check versions.len == 1
    check versions[0].version == JalvVersion
    check versions[0].sourceRevision == "v" & JalvVersion
    check versions[0].sourceUrl == JalvSourceUrl
    check versions[0].sourceRepository == JalvSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("jalvSource") ==
      @JalvNativeBuildDeps
    check registeredBuildDeps("jalvSource") == @JalvBuildDeps
    check registeredRuntimeDeps("jalvSource") == @JalvBuildDeps

  test "meets the version matrix jalv's meson.build requires":
    let deps = registeredBuildDeps("jalvSource")
    for dep in ["zix >=0.8.0", "serd >=0.32.2", "sord >=0.16.16",
                "lv2 >=1.18.0", "sratom >=0.6.4", "lilv >=0.28.0",
                "suil >=0.10.0"]:
      check dep in deps

  test "the configurables are registered with nixpkgs' defaults":
    let keys = registeredConfigKeys()
    for key in [JalvJackConfigKey, JalvGtk3ConfigKey, JalvQt6ConfigKey,
                JalvSuilConfigKey]:
      check key in keys
    check readConfigurable[bool](JalvJackConfigKey)
    check readConfigurable[bool](JalvGtk3ConfigKey)
    check not readConfigurable[bool](JalvQt6ConfigKey)
    check readConfigurable[bool](JalvSuilConfigKey)

  test "the default build is the JACK backend with the GTK 3 front end":
    let options = setupOptions()
    for option in JalvConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check "jack=enabled" in options
    check "portaudio=disabled" in options
    check "gtk3=enabled" in options
    check "qt6=disabled" in options
    check "qt5=disabled" in options
    check "suil=enabled" in options
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "exactly one audio backend is selected for either choice":
    for jack in [true, false]:
      let options = jalvMesonOptions(jack, true, false, true)
      check options.countIt(it.endsWith("=enabled") and
        (it.startsWith("jack=") or it.startsWith("portaudio="))) == 1

  test "overriding the configurables reaches the Meson options":
    setConfigurable[bool](JalvQt6ConfigKey, true)
    setConfigurable[bool](JalvJackConfigKey, false)
    try:
      let options = setupOptions()
      check "qt6=enabled" in options
      check "jack=disabled" in options
      check "portaudio=enabled" in options
    finally:
      resetConfigurable(JalvQt6ConfigKey)
      resetConfigurable(JalvJackConfigKey)
    check "jack=enabled" in setupOptions()

  test "publishes the console and GTK 3 hosts":
    let artifacts = registeredArtifacts("jalvSource")
    check artifacts.mapIt(it.artifactName) == @["jalv", "jalvGtk3"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "jalvSource"
