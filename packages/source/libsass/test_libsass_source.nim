## Interface and graph-shape tests for the libsass source recipe.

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

suite "libsassSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("libsassSource")
    check spec.url == LibsassSourceUrl
    check spec.url.startsWith(LibsassSourceRepository & "/archive/refs/tags/")
    check spec.url.endsWith("/" & LibsassVersion & ".tar.gz")
    check spec.hashHex == LibsassSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libsassSource")
    check versions.len == 1
    check versions[0].version == LibsassVersion
    check versions[0].sourceRevision == LibsassVersion
    check versions[0].sourceUrl == LibsassSourceUrl
    check versions[0].sourceRepository == LibsassSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libsassSource") ==
      @LibsassNativeBuildDeps
    check registeredBuildDeps("libsassSource").len == 0
    check registeredRuntimeDeps("libsassSource").len == 0

  test "fixes the version before autoreconf runs":
    resetBuildActionRegistry()
    buildLibsassSourcePackage()
    let (action, script) = configureScript()
    # version.sh reads LIBSASS_VERSION when autoconf expands AC_INIT, so it
    # has to be in the environment of the action that runs autoreconf.
    check action.envValue("LIBSASS_VERSION") == LibsassVersion
    check script.find("autoreconf -fi") < script.find("/configure")
    # automake writes GNUmakefile here; it is the declared configure output.
    check "GNUmakefile" in action.outputs.mapIt(it.extractFilename)
    check "Makefile" notin action.outputs.mapIt(it.extractFilename)
    # In-tree: configure must replace the shipped "[NA]" version header,
    # which is the one upstream compiles against.
    check "rm -rf -- build" notin script
    check "mkdir -p src && cd src && " in script
    for option in LibsassConfigureOptions:
      check option in script
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libsassSource")
    check artifacts.mapIt(it.artifactName) == @["libsass"]
    check artifacts[0].packageName == "libsassSource"
    check artifacts[0].kind == dakLibrary
