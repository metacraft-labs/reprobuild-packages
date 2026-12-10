## Interface and graph-shape tests for the nInvaders source recipe.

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

proc prepareScript(): string =
  ## The configure-less preparation edge: source patches, then a copy of
  ## the patched tree into the build directory.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "cp -aL src/. build/" in argv[2]:
      return argv[2]
  raise newException(ValueError, "preparation action not found")

suite "ninvadersSource source recipe":
  test "pins the SourceForge release":
    let spec = registeredFetchSpec("ninvadersSource")
    check spec.url == NinvadersSourceUrl
    check spec.url.endsWith("/ninvaders/0.1.1/ninvaders-0.1.1.tar.gz")
    check spec.hashHex == NinvadersSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ninvadersSource")
    check versions.len == 1
    check versions[0].version == NinvadersVersion
    check versions[0].sourceUrl == NinvadersSourceUrl
    check versions[0].sourceRepository == NinvadersSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ninvadersSource") ==
      @NinvadersNativeBuildDeps
    check registeredBuildDeps("ninvadersSource") == @NinvadersBuildDeps
    check registeredRuntimeDeps("ninvadersSource") == @NinvadersBuildDeps

  test "adds an install target before copying the tree":
    resetBuildActionRegistry()
    buildNinvadersSourcePackage()
    let script = prepareScript()
    check script.startsWith(
      "set -e; " & NinvadersSourcePatches.join("; ") & "; ")
    check "../src/configure" notin script
    let patch = NinvadersSourcePatches[0]
    check patch.startsWith("grep -q '^install:' ./src/Makefile || ")
    check "cp -f nInvaders $(DESTDIR)/usr/bin/ninvaders" in patch
    check patch.endsWith(" >> ./src/Makefile")

  test "compiles as C17 with common symbols and links the split ncurses":
    resetBuildActionRegistry()
    buildNinvadersSourcePackage()
    let build = actionById("autotools-make-build-ninvadersSource-build")
    check build.argValues("targets").len == 0
    let buildVars = build.argValues("vars")
    check "CFLAGS=-O3 -Wall -std=gnu17 -fcommon" in buildVars
    check "LIBS=-lncursesw -ltinfow" in buildVars
    let install = actionById("autotools-make-install-ninvadersSource-build")
    check install.argValues("targets") == @["install"]
    let installVars = install.argValues("vars")
    for value in NinvadersMakeVars:
      check value in installVars
    check installVars.anyIt(it.startsWith("DESTDIR="))

  test "publishes the game under its lower-case name":
    let artifacts = registeredArtifacts("ninvadersSource")
    check artifacts.mapIt(it.artifactName) == @["ninvaders"]
    check artifacts[0].packageName == "ninvadersSource"
    check artifacts[0].kind == dakExecutable
