## Interface and graph-shape tests for the darkhttpd source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "darkhttpdSource source recipe":
  test "pins the commit upstream's v1.17 tag names, by its archive digest":
    let spec = registeredFetchSpec("darkhttpdSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/emikulic/darkhttpd"
    check spec.gitRevision == DarkhttpdCommit
    check spec.gitRevision.len == 40
    check spec.gitRevision.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check spec.hashAlg == dshaSha256
    check spec.hashHex == DarkhttpdArchiveSha256
    # A `git archive` carries no top-level directory.
    check spec.extractStrip == 0

    let versions = registeredVersions("darkhttpdSource")
    check versions.len == 1
    check versions[0].version == DarkhttpdVersion
    check versions[0].sourceRevision == DarkhttpdCommit
    check versions[0].sourceRepository == DarkhttpdSourceRepository
    check DarkhttpdTag == "v1.17"

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("darkhttpdSource") ==
      @DarkhttpdNativeBuildDeps
    check registeredBuildDeps("darkhttpdSource").len == 0
    check registeredRuntimeDeps("darkhttpdSource").len == 0

  test "drives upstream's Makefile without a configure step":
    resetBuildActionRegistry()
    buildDarkhttpdSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      check "CC=gcc" in vars
      check not vars.anyIt(it.startsWith("CFLAGS="))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["all"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "stages the binary as usr/bin/darkhttpd after the install edge":
    resetBuildActionRegistry()
    buildDarkhttpdSourcePackage()
    var found = false
    for action in registeredBuildActions():
      if action.id.startsWith("autotools-la-cleanup-darkhttpdSource"):
        found = true
        let script = action.argByName("argv").encodedValues().join(" ")
        check script.contains(DarkhttpdInstallCommand)
    check found
    check DarkhttpdInstallCommand.contains("/usr/bin/darkhttpd")

  test "publishes the server":
    let artifacts = registeredArtifacts("darkhttpdSource")
    check artifacts.mapIt(it.artifactName) == @["darkhttpd"]
    check artifacts[0].packageName == "darkhttpdSource"
    check artifacts[0].kind == dakExecutable
