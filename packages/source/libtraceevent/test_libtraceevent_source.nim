## Contract tests for the libtraceevent source recipe.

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

suite "libtraceeventSource source recipe":
  test "pins the cgit snapshot of the release tag":
    let spec = registeredFetchSpec("libtraceeventSource")
    check spec.url == LibtraceeventSourceUrl
    check spec.url.startsWith(LibtraceeventSourceRepository & "/snapshot/")
    check spec.url.endsWith("/libtraceevent-1.9.1.tar.gz")
    check spec.hashHex == LibtraceeventSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libtraceeventSource")
    check versions.len == 1
    check versions[0].version == LibtraceeventVersion
    check versions[0].sourceRevision == "libtraceevent-1.9.1"
    check versions[0].sourceUrl == LibtraceeventSourceUrl
    check versions[0].sourceRepository == LibtraceeventSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libtraceeventSource") ==
      @LibtraceeventNativeBuildDeps
    check registeredBuildDeps("libtraceeventSource").len == 0
    check registeredRuntimeDeps("libtraceeventSource").len == 0

  test "the plugins configurable defaults on and picks the install target":
    check LibtraceeventPluginsConfigKey in registeredConfigKeys()
    check libtraceeventPluginsRequested()
    check libtraceeventInstallTarget(plugins = true) == "install"
    check libtraceeventInstallTarget(plugins = false) == "install_libs"

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibtraceeventSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in LibtraceeventMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "ninja"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libtraceeventSource")
    check artifacts.mapIt(it.artifactName) == @["libTraceevent"]
    check artifacts[0].packageName == "libtraceeventSource"
    check artifacts[0].kind == dakLibrary
