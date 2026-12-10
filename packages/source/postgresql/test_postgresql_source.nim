## Interface and graph-shape tests for the PostgreSQL source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const OptionKeys = [
  "package.postgresqlSource.icu",
  "package.postgresqlSource.libxml",
  "package.postgresqlSource.plperl",
  "package.postgresqlSource.plpython",
]

proc resetOptions() =
  for key in OptionKeys:
    resetConfigurable(key)

proc setupArguments(): seq[string] =
  ## The encoded arguments of the one `meson setup` action, the one that
  ## carries the recipe's feature options.
  var found = 0
  for action in registeredBuildActions():
    let values = action.call.arguments.mapIt(it.encodedValue)
    if values.anyIt("ssl=openssl" in it):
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

suite "postgresqlSource source recipe":
  test "pins the upstream source release":
    let spec = registeredFetchSpec("postgresqlSource")
    check spec.url == PostgresqlSourceUrl
    check spec.url.startsWith("https://ftp.postgresql.org/pub/source/v" &
      PostgresqlVersion & "/")
    check spec.url.endsWith(".tar.bz2")
    check spec.hashHex == PostgresqlSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("postgresqlSource")
    check versions.len == 1
    check versions[0].version == PostgresqlVersion
    check versions[0].sourceRevision == "REL_19_0"

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("postgresqlSource") ==
      @PostgresqlNativeBuildDeps
    check registeredBuildDeps("postgresqlSource") == @PostgresqlBuildDeps
    check registeredRuntimeDeps("postgresqlSource") == @PostgresqlBuildDeps

  test "defaults: every feature explicit, ICU and libxml on, PLs off":
    resetOptions()
    resetGraph()
    buildPostgresqlSourcePackage()
    let args = setupArguments()
    for option in PostgresqlMesonOptions:
      check args.mentions(option)
    check args.mentions("icu=enabled")
    check args.mentions("libxml=enabled")
    check args.mentions("plperl=disabled")
    check args.mentions("plpython=disabled")
    for action in registeredBuildActions():
      check action.call.packageName notin ["cmake", "make"]

  test "the feature switches reach meson":
    setConfigurable[bool]("package.postgresqlSource.icu", false)
    setConfigurable[bool]("package.postgresqlSource.libxml", false)
    setConfigurable[bool]("package.postgresqlSource.plperl", true)
    setConfigurable[bool]("package.postgresqlSource.plpython", true)
    try:
      resetGraph()
      buildPostgresqlSourcePackage()
      let args = setupArguments()
      check args.mentions("icu=disabled")
      check args.mentions("libxml=disabled")
      check args.mentions("plperl=enabled")
      check args.mentions("plpython=enabled")
    finally:
      resetOptions()

  test "publishes the server, the client tools and libpq":
    let artifacts = registeredArtifacts("postgresqlSource")
    check artifacts.filterIt(it.kind == dakExecutable).mapIt(it.artifactName) ==
      @PostgresqlExecutables
    check artifacts.filterIt(it.kind == dakLibrary).mapIt(it.artifactName) ==
      @["libPq"]
