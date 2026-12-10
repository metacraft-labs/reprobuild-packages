## Interface and graph-shape tests for the unixODBC source recipe.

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

proc resetGraph() =
  ## Each graph build registers its actions and their implicit target
  ## names; clear both before building the graph again.
  resetBuildActionRegistry()
  resetTargetExportRegistry()

suite "unixodbcSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("unixodbcSource")
    check spec.url == UnixodbcSourceUrl
    check spec.url.startsWith("https://www.unixodbc.org/unixODBC-")
    check spec.url.endsWith(UnixodbcVersion & ".tar.gz")
    check spec.hashHex == UnixodbcSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("unixodbcSource")
    check versions.len == 1
    check versions[0].version == UnixodbcVersion
    check versions[0].sourceRevision == "v" & UnixodbcVersion
    check versions[0].sourceRepository == UnixodbcSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("unixodbcSource") ==
      @UnixodbcNativeBuildDeps
    check registeredBuildDeps("unixodbcSource").len == 0
    check registeredRuntimeDeps("unixodbcSource").len == 0

  test "configures the system sysconfdir and the bundled libltdl":
    resetGraph()
    buildUnixodbcSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      let rendered = $action.call.arguments.mapIt(it.encodedValue)
      if "--sysconfdir=/etc" notin rendered: continue
      inc configures
      for option in UnixodbcConfigureOptions:
        check option in rendered
    check configures == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the tools and the three shared libraries":
    let artifacts = registeredArtifacts("unixodbcSource")
    check artifacts.filterIt(it.kind == dakExecutable).mapIt(it.artifactName) ==
      @UnixodbcExecutables
    check artifacts.filterIt(it.kind == dakLibrary).mapIt(it.artifactName) ==
      @UnixodbcLibraries
    for artifact in artifacts:
      check artifact.packageName == "unixodbcSource"

  test "installs into the staging root, never the host's /etc":
    resetGraph()
    buildUnixodbcSourcePackage()
    var installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make": continue
      let targets = action.argByName("targets").encodedValues()
      if targets == @["install"]:
        inc installs
        check action.argByName("vars").encodedValues().anyIt(
          it.startsWith("DESTDIR="))
    check installs == 1
