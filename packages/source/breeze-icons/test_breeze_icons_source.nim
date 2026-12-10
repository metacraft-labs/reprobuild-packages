## Interface and graph-shape tests for the breeze-icons source recipe.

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

proc cmakeConfigureActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      result.add(action)

suite "breezeIconsSource source recipe":
  test "pins the KDE Frameworks release tarball":
    let spec = registeredFetchSpec("breezeIconsSource")
    check spec.url == BreezeIconsSourceUrl
    check spec.url.startsWith("https://download.kde.org/stable/frameworks/6.10/")
    check spec.url.endsWith("/breeze-icons-" & BreezeIconsVersion & ".tar.xz")
    check spec.hashHex == BreezeIconsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("breezeIconsSource")
    check versions.len == 1
    check versions[0].version == BreezeIconsVersion
    check versions[0].sourceRevision == "v" & BreezeIconsVersion
    check versions[0].sourceUrl == BreezeIconsSourceUrl
    check versions[0].sourceRepository == BreezeIconsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("breezeIconsSource") ==
      @BreezeIconsNativeBuildDeps
    # The DSL appends the display stack every Qt6 consumer needs
    # (libxkbcommon and mesa) after the authored entries.
    check registeredBuildDeps("breezeIconsSource") ==
      @BreezeIconsBuildDeps & @["libxkbcommon >=1.5", "mesa >=23.3"]
    check registeredRuntimeDeps("breezeIconsSource") == @["qt6-base >=6.6"]

  test "requires extra-cmake-modules from the same frameworks release":
    check "extra-cmake-modules >=6.10" in registeredBuildDeps("breezeIconsSource")

  test "configures without icon generation or a host icon cache":
    resetBuildActionRegistry()
    buildBreezeIconsSourcePackage()
    let configures = cmakeConfigureActions()
    check configures.len == 1
    let vars = configures[0].argByName("cacheVars").encodedValues()
    for value in BreezeIconsCacheVars:
      check value in vars
    check "WITH_ICON_GENERATION=OFF" in vars
    check vars.anyIt(it.startsWith("GTK_UPDATE_ICON_CACHE_EXECUTABLE=") and
      it.endsWith("-NOTFOUND"))
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "publishes the icon resource library":
    let artifacts = registeredArtifacts("breezeIconsSource")
    check artifacts.mapIt(it.artifactName) == @["libKF6BreezeIcons"]
    check artifacts[0].packageName == "breezeIconsSource"
    check artifacts[0].kind == dakLibrary
