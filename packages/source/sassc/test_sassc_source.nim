## Interface and graph-shape tests for the sassc source recipe.

import std/[os, sequtils, strutils, unittest]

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

proc envValue(action: BuildActionDef; name: string): string =
  for (key, value) in action.env:
    if key == name:
      return value
  ""

proc configureScript(): (BuildActionDef, string) =
  ## The inline `sh -c` action that regenerates and runs `configure`.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        let argv = arg.encodedValues()
        if argv.len == 3 and argv[0] == "sh" and
            "configure" in argv[2] and "autoreconf -fi" in argv[2]:
          return (action, argv[2])
  raise newException(ValueError, "configure action not found")

suite "sasscSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("sasscSource")
    check spec.url == SasscSourceUrl
    check spec.url.startsWith(SasscSourceRepository & "/archive/refs/tags/")
    check spec.url.endsWith("/" & SasscVersion & ".tar.gz")
    check spec.hashHex == SasscSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sasscSource")
    check versions.len == 1
    check versions[0].version == SasscVersion
    check versions[0].sourceRevision == SasscVersion
    check versions[0].sourceUrl == SasscSourceUrl
    check versions[0].sourceRepository == SasscSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("sasscSource") ==
      @SasscNativeBuildDeps
    check registeredBuildDeps("sasscSource") == @SasscBuildDeps
    check registeredRuntimeDeps("sasscSource") == @SasscBuildDeps

  test "fixes the version before autoreconf runs":
    resetBuildActionRegistry()
    buildSasscSourcePackage()
    let (action, script) = configureScript()
    # version.sh reads SASSC_VERSION when autoconf expands AC_INIT, so it
    # has to be in the environment of the action that runs autoreconf.
    check action.envValue("SASSC_VERSION") == SasscVersion
    check script.find("autoreconf -fi") < script.find("/configure")
    # automake writes GNUmakefile here; it is the declared configure output.
    check "GNUmakefile" in action.outputs.mapIt(it.extractFilename)
    check "Makefile" notin action.outputs.mapIt(it.extractFilename)
    # In-tree: configure must replace the shipped "[NA]" version header,
    # which is the one upstream compiles against.
    check "rm -rf -- build" notin script
    check "mkdir -p src && cd src && " in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the command-line compiler":
    let artifacts = registeredArtifacts("sasscSource")
    check artifacts.mapIt(it.artifactName) == @["sassc"]
    check artifacts[0].packageName == "sasscSource"
    check artifacts[0].kind == dakExecutable
