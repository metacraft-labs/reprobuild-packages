## Interface and graph-shape tests for the cbonsai source recipe.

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

suite "cbonsaiSource source recipe":
  test "pins GitLab's archive of the v1.4.2 tag":
    let spec = registeredFetchSpec("cbonsaiSource")
    check spec.url == CbonsaiSourceUrl
    check spec.url.startsWith(CbonsaiSourceRepository & "/-/archive/v" &
      CbonsaiVersion & "/")
    check spec.hashHex == CbonsaiSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cbonsaiSource")
    check versions.len == 1
    check versions[0].version == CbonsaiVersion
    check versions[0].sourceRevision == "v" & CbonsaiVersion
    check versions[0].sourceUrl == CbonsaiSourceUrl
    check versions[0].sourceRepository == CbonsaiSourceRepository

  test "declares ncurses as its build and runtime dependency":
    check registeredAuthoredNativeBuildDeps("cbonsaiSource") ==
      @CbonsaiNativeBuildDeps
    check registeredBuildDeps("cbonsaiSource") == @CbonsaiBuildDeps
    check registeredRuntimeDeps("cbonsaiSource") == @CbonsaiBuildDeps
    check "pkg-config" notin registeredBuildDeps("cbonsaiSource")
    check "pkg-config" notin registeredRuntimeDeps("cbonsaiSource")

  test "links the wide-character panel, curses and terminfo libraries":
    resetBuildActionRegistry()
    buildCbonsaiSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in CbonsaiMakeVars:
        check value in vars
      check "LDLIBS=-lpanelw -lncursesw -ltinfow" in vars
      check not vars.anyIt(it.startsWith("CFLAGS="))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the cbonsai executable":
    let artifacts = registeredArtifacts("cbonsaiSource")
    check artifacts.mapIt(it.artifactName) == @["cbonsai"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "cbonsaiSource"
