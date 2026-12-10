## Interface and graph-shape tests for the lolcat source recipe.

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

proc prepareScript(): string =
  resetBuildActionRegistry()
  buildLolcatSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.argByName("argv").encodedValues()[2]
  raise newException(ValueError, "lolcat prepare action is missing")

suite "lolcatSource source recipe":
  test "pins the content-addressed copy of the v1.5 tag archive":
    let spec = registeredFetchSpec("lolcatSource")
    check spec.url == LolcatSourceUrl
    check "/sha512/" & LolcatArchiveSha512 & "/" in spec.url
    check LolcatArchiveSha512.len == 128
    check spec.hashHex == LolcatSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lolcatSource")
    check versions.len == 1
    check versions[0].version == LolcatVersion
    check versions[0].sourceRevision == "v" & LolcatVersion
    check versions[0].sourceUrl == LolcatSourceUrl
    check versions[0].sourceRepository == LolcatSourceRepository

  test "needs only a C toolchain and sed":
    check registeredAuthoredNativeBuildDeps("lolcatSource") ==
      @LolcatNativeBuildDeps
    check registeredBuildDeps("lolcatSource").len == 0
    check registeredRuntimeDeps("lolcatSource").len == 0

  test "installs under usr/bin instead of treating DESTDIR as bin":
    let script = prepareScript()
    let fixAt = script.find(LolcatInstallFix)
    check fixAt >= 0
    check fixAt < script.find("cp -aL ")
    check "$(DESTDIR)/usr/bin/lolcat" in LolcatInstallFix
    check "$(DESTDIR)/usr/bin/censor" in LolcatInstallFix

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLolcatSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in LolcatMakeVars:
        check value in vars
      check not vars.anyIt(it.startsWith("CFLAGS="))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes lolcat and censor":
    let artifacts = registeredArtifacts("lolcatSource")
    check artifacts.mapIt(it.artifactName) == @LolcatExecutables
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "lolcatSource"
