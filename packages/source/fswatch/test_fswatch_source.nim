## Interface, configurable and graph-shape tests for the fswatch source
## recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
import ./repro

proc configureScripts(): seq[string] =
  ## The shell script of every configure action the build registered.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.contains("/configure"):
        result.add(arg.encodedValue)

proc configureActions(): seq[BuildActionDef] =
  ## Every configure action the build registered.
  for action in registeredBuildActions():
    if action.call.arguments.anyIt(it.encodedValue.contains("/configure")):
      result.add(action)

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

suite "fswatchSource source recipe":
  test "pins the release's distribution tarball":
    let spec = registeredFetchSpec("fswatchSource")
    check spec.url == FswatchSourceUrl
    check spec.url.startsWith(FswatchSourceRepository &
      "/releases/download/" & FswatchVersion & "/")
    check spec.hashHex == FswatchSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("fswatchSource")
    check versions.len == 1
    check versions[0].version == FswatchVersion
    check versions[0].sourceRevision == FswatchVersion
    check versions[0].sourceUrl == FswatchSourceUrl
    check versions[0].sourceRepository == FswatchSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fswatchSource") ==
      @FswatchNativeBuildDeps
    check registeredBuildDeps("fswatchSource").len == 0
    check registeredRuntimeDeps("fswatchSource").len == 0

  test "publishes the command and its library":
    let artifacts = registeredArtifacts("fswatchSource")
    check artifacts.mapIt(it.artifactName) == @["fswatch", "libfswatch"]
    check artifacts.mapIt(it.kind) == @[dakExecutable, dakLibrary]
    for artifact in artifacts:
      check artifact.packageName == "fswatchSource"

  test "links the command with a run path to its own library":
    let rpath = (
      "LDFLAGS",
      "-Wl,-rpath," & sourcePackageInstallPath("fswatch", "usr", "lib"))
    check fswatchBuildEnvironment() == @[rpath]

    resetBuildActionRegistry()
    buildFswatchSourcePackage()
    let configures = configureActions()
    check configures.len == 1
    for action in configures:
      check rpath in action.env
    check rpath in actionById(
      "autotools-make-build-fswatchSource-build").env
    check rpath in actionById(
      "autotools-make-install-fswatchSource-build").env

suite "fswatchSource nls configurable":
  test "is registered and defaults to on":
    check FswatchNlsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](FswatchNlsConfigKey)
    check fswatchNlsRequested()

  test "renders the configure options for both settings":
    check fswatchConfigureOptions(true) ==
      @["--disable-static", "--enable-nls"]
    check fswatchConfigureOptions(false) ==
      @["--disable-static", "--disable-nls"]

  test "the default build configures with Native Language Support":
    resetBuildActionRegistry()
    buildFswatchSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    for script in scripts:
      check "--disable-static" in script
      check "--enable-nls" in script
      check "--disable-nls" notin script

  test "overriding the configurable turns it off":
    setConfigurable[bool](FswatchNlsConfigKey, false)
    try:
      check not fswatchNlsRequested()
      resetBuildActionRegistry()
      buildFswatchSourcePackage()
      let scripts = configureScripts()
      check scripts.len == 1
      for script in scripts:
        check "--disable-nls" in script
        check "--enable-nls" notin script
    finally:
      resetConfigurable(FswatchNlsConfigKey)
