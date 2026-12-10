## Interface and graph-shape tests for the nSnake source recipe.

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

suite "nsnakeSource source recipe":
  test "pins the SourceForge release":
    let spec = registeredFetchSpec("nsnakeSource")
    check spec.url == NsnakeSourceUrl
    check spec.url.endsWith("/GNU-Linux/nsnake-3.0.1.tar.gz")
    check spec.hashHex == NsnakeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("nsnakeSource")
    check versions.len == 1
    check versions[0].version == NsnakeVersion
    check versions[0].sourceRevision == "v" & NsnakeVersion
    check versions[0].sourceUrl == NsnakeSourceUrl
    check versions[0].sourceRepository == NsnakeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("nsnakeSource") ==
      @NsnakeNativeBuildDeps
    check registeredBuildDeps("nsnakeSource") == @NsnakeBuildDeps
    check registeredRuntimeDeps("nsnakeSource") == @NsnakeBuildDeps

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildNsnakeSourcePackage()
    for action in registeredBuildActions():
      let argv = action.argValues("argv")
      if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"]:
        check "../src/configure" notin argv[2]
    let build = actionById("autotools-make-build-nsnakeSource-build")
    check build.argValues("targets").len == 0
    let buildVars = build.argValues("vars")
    for value in NsnakeMakeVars:
      check value in buildVars
    let install = actionById("autotools-make-install-nsnakeSource-build")
    check install.argValues("targets") == @["install"]
    let installVars = install.argValues("vars")
    for value in NsnakeMakeVars:
      check value in installVars
    check installVars.anyIt(it.startsWith("DESTDIR="))

  test "links the split ncurses and pins the build date":
    check "LDFLAGS=-lncursesw -ltinfow" in NsnakeMakeVars
    # The Makefile would otherwise stamp the month of the build into the
    # binary and the man page.
    check "DATE=Aug2014" in NsnakeMakeVars

  test "publishes the game":
    let artifacts = registeredArtifacts("nsnakeSource")
    check artifacts.mapIt(it.artifactName) == @["nsnake"]
    check artifacts[0].packageName == "nsnakeSource"
    check artifacts[0].kind == dakExecutable
