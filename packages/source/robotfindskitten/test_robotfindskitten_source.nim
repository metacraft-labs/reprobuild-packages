## Interface and graph-shape tests for the robotfindskitten source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "action not found: " & id)

proc configureScript(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "robotfindskittenSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("robotfindskittenSource")
    check spec.url == RobotfindskittenSourceUrl
    check spec.url.startsWith(RobotfindskittenSourceRepository &
      "/releases/download/3.0000000.726/")
    check spec.hashHex == RobotfindskittenSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("robotfindskittenSource")
    check versions.len == 1
    check versions[0].version == RobotfindskittenVersion
    check versions[0].sourceUrl == RobotfindskittenSourceUrl
    check versions[0].sourceRepository == RobotfindskittenSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("robotfindskittenSource") ==
      @RobotfindskittenNativeBuildDeps
    check registeredBuildDeps("robotfindskittenSource") ==
      @RobotfindskittenBuildDeps
    check registeredRuntimeDeps("robotfindskittenSource") ==
      @RobotfindskittenBuildDeps

  test "points the curses probe at the wide-character library":
    resetBuildActionRegistry()
    buildRobotfindskittenSourcePackage()
    let script = configureScript()
    check script.startsWith(
      "set -e; " & RobotfindskittenSourcePatches.join("; ") & "; ")
    check script.endsWith("../src/configure --prefix=/usr " &
      RobotfindskittenConfigureOptions.join(" ") &
      " && : > .repro-configure.stamp")
    check RobotfindskittenSourcePatches ==
      ["sed -i 's/-lncurses\\b/-lncursesw/g' ./src/configure"]
    check RobotfindskittenConfigureOptions == ["LIBS=-ltinfow"]

  test "installs the program on PATH without the Texinfo manual":
    resetBuildActionRegistry()
    buildRobotfindskittenSourcePackage()
    let build = actionById(
      "autotools-make-build-robotfindskittenSource-build")
    check build.argValues("targets").len == 0
    for value in RobotfindskittenMakeVars:
      check value in build.argValues("vars")
    let install = actionById(
      "autotools-make-install-robotfindskittenSource-build")
    check install.argValues("targets") == @["install"]
    let vars = install.argValues("vars")
    check "INFO_DEPS=" in vars
    check "execgamesdir=/usr/bin" in vars
    check vars.anyIt(it.startsWith("DESTDIR="))

  test "publishes the game":
    let artifacts = registeredArtifacts("robotfindskittenSource")
    check artifacts.mapIt(it.artifactName) == @["robotfindskitten"]
    check artifacts[0].packageName == "robotfindskittenSource"
    check artifacts[0].kind == dakExecutable
