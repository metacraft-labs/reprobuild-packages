## Interface and graph-shape tests for the iperf 2 source recipe.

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
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "iperfSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("iperfSource")
    check spec.url == IperfSourceUrl
    check spec.url ==
      "https://downloads.sourceforge.net/project/iperf2/iperf-2.2.2.tar.gz"
    check spec.hashHex == IperfSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("iperfSource")
    check versions.len == 1
    check versions[0].version == IperfVersion
    check versions[0].sourceRevision == IperfVersion
    check versions[0].sourceUrl == IperfSourceUrl
    check versions[0].sourceRepository == IperfSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("iperfSource") ==
      @IperfNativeBuildDeps
    check registeredBuildDeps("iperfSource").len == 0
    check registeredRuntimeDeps("iperfSource").len == 0

  test "configuration utilities are build-machine dependencies only":
    for tool in ["awk", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("iperfSource")
      check tool notin registeredBuildDeps("iperfSource")
      check tool notin registeredRuntimeDeps("iperfSource")

  test "runs the shipped configure out of tree with fast sampling":
    resetBuildActionRegistry()
    buildIperfSourcePackage()
    let script = configureScript()
    check script.endsWith(
      "../src/configure --prefix=/usr --enable-fastsampling" &
      " && : > .repro-configure.stamp")
    check "autoreconf" notin script
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check action.argValues("vars").anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the iperf command":
    let artifacts = registeredArtifacts("iperfSource")
    check artifacts.mapIt(it.artifactName) == @["iperf"]
    check artifacts[0].packageName == "iperfSource"
    check artifacts[0].kind == dakExecutable
