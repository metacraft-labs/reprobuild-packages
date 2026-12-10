## Contract tests for the_silver_searcher (ag) source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureScript(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "theSilverSearcherSource source recipe":
  test "pins the signed release tarball":
    let spec = registeredFetchSpec("theSilverSearcherSource")
    check spec.url == TheSilverSearcherSourceUrl
    check spec.url == "https://geoff.greer.fm/ag/releases/" &
      "the_silver_searcher-2.2.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == TheSilverSearcherSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("theSilverSearcherSource")
    check versions.len == 1
    check versions[0].version == TheSilverSearcherVersion
    check versions[0].sourceRevision == "2.2.0"
    check versions[0].sourceUrl == TheSilverSearcherSourceUrl
    check versions[0].sourceRepository == TheSilverSearcherSourceRepository

  test "declares the build tools and the catalog libraries":
    check registeredAuthoredNativeBuildDeps("theSilverSearcherSource") ==
      @TheSilverSearcherNativeBuildDeps
    check registeredBuildDeps("theSilverSearcherSource") ==
      @TheSilverSearcherBuildDeps
    check registeredRuntimeDeps("theSilverSearcherSource") ==
      @TheSilverSearcherBuildDeps

  test "uses the shipped configure and links libgcc_s":
    resetBuildActionRegistry()
    buildTheSilverSearcherSourcePackage()
    let script = configureScript()
    check script.endsWith("/configure --prefix=/usr " &
      TheSilverSearcherConfigureOptions.join(" ") &
      " && : > .repro-configure.stamp")
    check "autoreconf" notin script

  test "installs the bash completion where bash-completion loads it":
    resetBuildActionRegistry()
    buildTheSilverSearcherSourcePackage()
    let actions = makeActions()
    check actions.len == 2
    for action in actions:
      check action.argValues("vars").anyIt(it == TheSilverSearcherMakeVars[0])

  test "publishes the ag executable":
    let artifacts = registeredArtifacts("theSilverSearcherSource")
    check artifacts.mapIt(it.artifactName) == @["ag"]
    check artifacts[0].kind == dakExecutable
