## Interface and graph-shape tests for the MariaDB Connector/C source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const OptionKey = "package.mariadbConnectorCSource.staticPlugins"

proc configureArguments(): seq[string] =
  ## The encoded arguments of the one CMake configure action, the one that
  ## carries the connector's cache variables.
  var found = 0
  for action in registeredBuildActions():
    let values = action.call.arguments.mapIt(it.encodedValue)
    if values.anyIt("WITH_SSL=OPENSSL" in it):
      inc found
      result = values
  check found == 1

proc mentions(values: seq[string]; option: string): bool =
  values.anyIt(option in it)

proc resetGraph() =
  ## Each graph build registers its actions and their implicit target
  ## names; clear both before building the graph again.
  resetBuildActionRegistry()
  resetTargetExportRegistry()

suite "mariadbConnectorCSource source recipe":
  test "pins the upstream source release":
    let spec = registeredFetchSpec("mariadbConnectorCSource")
    check spec.url == MariadbConnectorCSourceUrl
    check spec.url.startsWith("https://archive.mariadb.org/connector-c-" &
      MariadbConnectorCVersion & "/")
    check spec.url.endsWith("-src.tar.gz")
    check spec.hashHex == MariadbConnectorCSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mariadbConnectorCSource")
    check versions.len == 1
    check versions[0].version == MariadbConnectorCVersion
    check versions[0].sourceRevision == "v" & MariadbConnectorCVersion
    check versions[0].sourceRepository == MariadbConnectorCSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("mariadbConnectorCSource") ==
      @MariadbConnectorCNativeBuildDeps
    check registeredBuildDeps("mariadbConnectorCSource") ==
      @MariadbConnectorCBuildDeps
    check registeredRuntimeDeps("mariadbConnectorCSource") ==
      @MariadbConnectorCBuildDeps

  test "configures every optional feature explicitly":
    resetConfigurable(OptionKey)
    resetGraph()
    buildMariadbConnectorCSourcePackage()
    let args = configureArguments()
    for option in MariadbConnectorCCmakeOptions:
      check args.mentions(option)
    for option in MariadbConnectorCStaticPluginOptions:
      check not args.mentions(option)
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "make"]

  test "staticPlugins builds the authentication plugins in":
    check readConfigurable[bool](OptionKey) == false
    setConfigurable[bool](OptionKey, true)
    try:
      resetGraph()
      buildMariadbConnectorCSourcePackage()
      let args = configureArguments()
      for option in MariadbConnectorCStaticPluginOptions:
        check args.mentions(option)
      check not args.mentions("CLIENT_PLUGIN_CLIENT_ED25519=STATIC")
    finally:
      resetConfigurable(OptionKey)

  test "publishes the shared library and mariadb_config":
    let artifacts = registeredArtifacts("mariadbConnectorCSource")
    check artifacts.mapIt(it.artifactName) == @["libMariadb", "mariadb_config"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakExecutable
