## Interface and graph-shape tests for the lsscsi source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

suite "lsscsiSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lsscsiSource")
    check spec.kind == dfkTarball
    check spec.url == "http://sg.danny.cz/scsi/lsscsi-0.32.tgz"
    check spec.url == LsscsiSourceUrl
    check spec.hashHex == LsscsiSourceHash
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("lsscsiSource")
    check versions.len == 1
    check versions[0].version == LsscsiVersion
    check versions[0].sourceRevision == "r0.32"
    check versions[0].sourceUrl == LsscsiSourceUrl
    check versions[0].sourceRepository == LsscsiSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lsscsiSource") ==
      @LsscsiNativeBuildDeps
    check registeredBuildDeps("lsscsiSource").len == 0
    check registeredRuntimeDeps("lsscsiSource").len == 0

  test "runs the shipped configure with the default options":
    resetBuildActionRegistry()
    buildLsscsiSourcePackage()
    let script = configureAction().argValues("argv")[2]
    # The tarball ships `configure`; nothing regenerates it.
    check "autoreconf" notin script
    check script.endsWith(
      "../src/configure --prefix=/usr && : > .repro-configure.stamp")
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the lsscsi command":
    let artifacts = registeredArtifacts("lsscsiSource")
    check artifacts.mapIt(it.artifactName) == @["lsscsi"]
    check artifacts[0].packageName == "lsscsiSource"
    check artifacts[0].kind == dakExecutable
