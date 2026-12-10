## Contract tests for the recode source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/recode/repro as recodeInterface

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split('\x1f')
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "recode configure action is missing")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "recodeSource source recipe":
  test "pins the upstream 3.7.17 release asset":
    let spec = registeredFetchSpec("recodeSource")
    check spec.kind == dfkTarball
    check spec.url == RecodeSourceUrl
    check spec.url ==
      "https://github.com/rrthomas/recode/releases/download/v3.7.17/" &
        "recode-3.7.17.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == RecodeSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("recodeSource")
    check versions.len == 1
    check versions[0].version == RecodeVersion
    check versions[0].sourceRevision == RecodeTag
    check versions[0].sourceUrl == RecodeSourceUrl
    check versions[0].sourceRepository == RecodeRepository

  test "declares the table generators and no library dependency":
    check registeredAuthoredNativeBuildDeps("recodeSource") ==
      @RecodeNativeBuildDeps
    check registeredBuildDeps("recodeSource").len == 0
    check registeredRuntimeDeps("recodeSource").len == 0

  test "configures a shared-only build and leaves the bindings off":
    resetBuildActionRegistry()
    buildRecodeSourcePackage()
    let script = configureScript()
    check "--prefix=/usr" in script
    for option in RecodeConfigureOptions:
      check option in script
    check "--enable-static" notin script
    # The Python bindings are built only by `make check`.
    for action in makeActions():
      for arg in action.call.arguments:
        if arg.name == "targets":
          check "check" notin arg.encodedValue.split('\x1f')

  test "publishes the recode program and the shared library":
    let artifacts = registeredArtifacts("recodeSource")
    check artifacts.mapIt(it.artifactName) == @["recode", "librecode"]
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary

    discard recodeInterface.recode
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "recode":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["recode"]
        check pkg.libraries.mapIt(it.name) == @["librecode"]
        check pkg.libraries[0].kind == lkShared
    check found
