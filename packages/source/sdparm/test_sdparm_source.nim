## Interface and graph-shape tests for the sdparm source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      check argv.len == 3
      return argv[^1]
  raise newException(ValueError, "the configure step is missing")

suite "sdparmSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("sdparmSource")
    check spec.url == SdparmSourceUrl
    check spec.url == "http://sg.danny.cz/sg/p/sdparm-1.12.tar.xz"
    check spec.hashHex == SdparmSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdparmSource")
    check versions.len == 1
    check versions[0].version == SdparmVersion
    check versions[0].sourceRevision == SdparmVersion
    check versions[0].sourceUrl == SdparmSourceUrl
    check versions[0].sourceRepository == SdparmSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sdparmSource") ==
      @SdparmNativeBuildDeps
    check registeredBuildDeps("sdparmSource").len == 0
    check registeredRuntimeDeps("sdparmSource").len == 0

  test "runs the shipped configure script with the bundled sg library":
    resetBuildActionRegistry()
    buildSdparmSourcePackage()
    let script = configureScript()
    check "/configure --prefix=/usr" in script
    for flag in SdparmConfigureOptions:
      check flag in script
    # No step regenerates the build system.
    check "autoreconf" notin script

  test "builds and installs with make":
    resetBuildActionRegistry()
    buildSdparmSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      # Configure options stay out of the make command lines.
      for flag in SdparmConfigureOptions:
        check flag notin vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the program":
    let artifacts = registeredArtifacts("sdparmSource")
    check artifacts.mapIt(it.artifactName) == @["sdparm"]
    check artifacts[0].packageName == "sdparmSource"
    check artifacts[0].kind == dakExecutable
