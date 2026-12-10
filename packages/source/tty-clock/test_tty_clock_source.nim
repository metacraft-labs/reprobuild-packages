## Interface and graph-shape tests for the tty-clock source recipe.

import std/[os, sequtils, strutils, unittest]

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

proc prepareScript(): string =
  resetBuildActionRegistry()
  buildTtyClockSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.argByName("argv").encodedValues()[2]
  raise newException(ValueError, "tty-clock prepare action is missing")

suite "ttyClockSource source recipe":
  test "pins Debian's copy of the v2.3 tag archive":
    let spec = registeredFetchSpec("ttyClockSource")
    check spec.url == TtyClockSourceUrl
    check spec.url.endsWith("/tty-clock_" & TtyClockVersion & ".orig.tar.gz")
    check spec.hashHex == TtyClockSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ttyClockSource")
    check versions.len == 1
    check versions[0].version == TtyClockVersion
    check versions[0].sourceRevision == "v" & TtyClockVersion
    check versions[0].sourceUrl == TtyClockSourceUrl
    check versions[0].sourceRepository == TtyClockSourceRepository

  test "declares ncurses as its build and runtime dependency":
    check registeredAuthoredNativeBuildDeps("ttyClockSource") ==
      @TtyClockNativeBuildDeps
    check registeredBuildDeps("ttyClockSource") == @TtyClockBuildDeps
    check registeredRuntimeDeps("ttyClockSource") == @TtyClockBuildDeps
    check "git" notin registeredBuildDeps("ttyClockSource")

  test "applies the date format-string fix before the build copy":
    let patch = currentSourcePath.parentDir / TtyClockPatch
    require fileExists(patch)
    let text = readFile(patch)
    check "4cfd73080da1964557484da620c401745d73881c" in text
    check "+          mvwprintw(ttyclock->datewin, (DATEWINH / 2), 1, \"%s\", " &
      "ttyclock->date.datestr);" in text
    let script = prepareScript()
    let patchAt = script.find(TtyClockPatchCommand)
    check patchAt >= 0
    check patchAt < script.find("cp -aL ")
    check "GIT_CEILING_DIRECTORIES" in TtyClockPatchCommand
    # A rerun over the already patched tree skips the patch.
    check "git apply -p1 --reverse --check ../" & TtyClockPatch & " 2>/dev/null || " in
      TtyClockPatchCommand

  test "names the wide-character ncurses libraries on the make command line":
    resetBuildActionRegistry()
    buildTtyClockSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in TtyClockMakeVars:
        check value in vars
      check "LDFLAGS=-lncursesw -ltinfow" in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the tty-clock executable":
    let artifacts = registeredArtifacts("ttyClockSource")
    check artifacts.mapIt(it.artifactName) == @["tty-clock"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "ttyClockSource"
