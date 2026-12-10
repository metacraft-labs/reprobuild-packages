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
  test "pins the tagged release commit as a git archive":
    let spec = registeredFetchSpec("lsscsiSource")
    check spec.kind == dfkGitArchive
    check spec.url == LsscsiRepository
    check spec.gitRevision == LsscsiCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == LsscsiArchiveSha256
    check spec.hashAlg == dshaSha256
    # `git archive` writes the tree at the archive root.
    check spec.extractStrip == 0

    let versions = registeredVersions("lsscsiSource")
    check versions.len == 1
    check versions[0].version == LsscsiVersion
    check versions[0].sourceRevision == LsscsiTag
    check versions[0].sourceUrl == LsscsiRepository
    check versions[0].sourceRepository == LsscsiRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lsscsiSource") ==
      @LsscsiNativeBuildDeps
    check registeredBuildDeps("lsscsiSource").len == 0
    check registeredRuntimeDeps("lsscsiSource") == @LsscsiRuntimeDeps

  test "regenerates configure, then runs the default configure":
    # The tagged tree has `configure.ac` and no generated `configure`.
    resetBuildActionRegistry()
    buildLsscsiSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check "autoreconf -fi" in script
    check script.find("autoreconf -fi") < script.find("../src/configure ")
    check script.endsWith(
      "../src/configure --prefix=/usr && : > .repro-configure.stamp")
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the lsscsi command":
    let artifacts = registeredArtifacts("lsscsiSource")
    check artifacts.mapIt(it.artifactName) == @["lsscsi"]
    check artifacts[0].packageName == "lsscsiSource"
    check artifacts[0].kind == dakExecutable
