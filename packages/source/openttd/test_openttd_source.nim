## Interface and graph-shape tests for the OpenTTD source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/openttd/repro" as openttdInterface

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

proc cmakeActions(subcommand: string): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == subcommand:
      result.add(action)

suite "openttdSource source recipe":
  test "pins upstream's source release by its published digest":
    let spec = registeredFetchSpec("openttdSource")
    check spec.url == OpenttdSourceUrl
    check spec.url ==
      "https://cdn.openttd.org/openttd-releases/15.3/openttd-15.3-source.tar.xz"
    check spec.hashHex == OpenttdSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("openttdSource")
    check versions.len == 1
    check versions[0].version == OpenttdVersion
    check versions[0].sourceRevision == OpenttdVersion
    check versions[0].sourceUrl == OpenttdSourceUrl
    check versions[0].sourceRepository == OpenttdSourceRepository

  test "declares the toolchain, the libraries and the base sets":
    check registeredAuthoredNativeBuildDeps("openttdSource") ==
      @OpenttdNativeBuildDeps
    check registeredBuildDeps("openttdSource") == @OpenttdBuildDeps
    check registeredRuntimeDeps("openttdSource") == @OpenttdRuntimeDeps
    check OpenttdRuntimeDeps == ["openttd-opengfx", "openttd-opensfx"]
    for name in ["zlib", "xz", "lzo", "libpng", "curl", "freetype",
                 "fontconfig", "harfbuzz", "icu", "sdl2-compat", "libglvnd"]:
      check OpenttdBuildDeps.anyIt(it.split(' ')[0] == name)

  test "configures a Release build into bin/ without host-only libraries":
    resetBuildActionRegistry()
    buildOpenttdSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in OpenttdCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_BUILD_TYPE=Release"))
    check cacheVars.anyIt(it.endsWith("CMAKE_INSTALL_BINDIR=bin"))
    for package in ["Fluidsynth", "OpusFile", "Allegro",
                    "unofficial-breakpad", "Grfcodec"]:
      check cacheVars.anyIt(
        it.endsWith("CMAKE_DISABLE_FIND_PACKAGE_" & package & "=TRUE"))
    check cacheVars.allIt(not it.contains("OPTION_DEDICATED"))
    check configures[0].argByName("generator").encodedValue == "Ninja"
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "make"]

  test "builds only the game target, with a pinned build date":
    check OpenttdBuildTarget == "openttd"
    check OpenttdExtraEnv == [("SOURCE_DATE_EPOCH", "0")]
    resetBuildActionRegistry()
    buildOpenttdSourcePackage()
    var builds = 0
    for action in registeredBuildActions():
      if action.id.startsWith("cmake-build-"):
        inc builds
        let argv = action.argByName("argv").encodedValues()
        check argv.len == 3
        check argv[0] == "sh"
        check argv[2].contains("\"--build\"")
        check argv[2].contains("\"--target\" \"openttd\"")
        check ("SOURCE_DATE_EPOCH", "0") in action.env
    check builds == 1

  test "publishes the game":
    let artifacts = registeredArtifacts("openttdSource")
    check artifacts.mapIt(it.artifactName) == @["openttd"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "openttdSource"

  test "the canonical interface names the program and upstream's archive":
    discard openttdInterface.openttd
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "openttd":
        found = true
        var names: seq[string]
        for exe in pkg.executables:
          names.add(exe.exportName)
        check names == @["openttd"]
        check pkg.libraries.len == 0
        let versions = registeredVersions("openttd")
        check versions.len == 1
        check versions[0].version == OpenttdVersion
        check versions[0].sourceRepository == OpenttdSourceRepository
    check found
