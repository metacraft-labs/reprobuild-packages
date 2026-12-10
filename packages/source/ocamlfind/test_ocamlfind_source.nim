## Interface and graph-shape tests for the ocamlfind source recipe.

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

proc scriptOf(statsId: string): string =
  for action in registeredBuildActions():
    if action.commandStatsId == statsId:
      return action.call.arguments.mapIt(it.encodedValue).join(" ")
  raise newException(ValueError, statsId & " action is missing")

suite "ocamlfindSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("ocamlfindSource")
    check spec.url == OcamlfindSourceUrl
    check spec.url.startsWith("https://download.camlcity.org/download/")
    check spec.hashHex == OcamlfindSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ocamlfindSource")
    check versions.len == 1
    check versions[0].version == OcamlfindVersion
    check versions[0].sourceRevision == "findlib-" & OcamlfindVersion
    check versions[0].sourceUrl == OcamlfindSourceUrl
    check versions[0].sourceRepository == OcamlfindSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ocamlfindSource") ==
      @OcamlfindNativeBuildDeps
    check registeredBuildDeps("ocamlfindSource").len == 0
    check registeredRuntimeDeps("ocamlfindSource") == @["ocaml >=4.08"]

  test "configures findlib's own options without --prefix":
    resetBuildActionRegistry()
    buildOcamlfindSourcePackage()
    let script = scriptOf("autotools_package.configure")
    check "--prefix" notin script
    check "/configure " & OcamlfindConfigureOptions.join(" ") in script
    check OcamlfindPostConfigure in script

  test "builds bytecode and native code, then installs":
    resetBuildActionRegistry()
    buildOcamlfindSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      check ".DEFAULT_GOAL=" & OcamlfindBuildGoal in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    check "$(MAKE) all\\n\\t$(MAKE) opt" in OcamlfindPostConfigure

  test "rewrites findlib.conf for the /usr layout after install":
    check OcamlfindPostInstall.endsWith(
      "> \"$REPRO_AUTOTOOLS_INSTALL_ROOT" & OcamlfindConfigPath & "\"")
    check "ldconf=\"ignore\"" in OcamlfindPostInstall
    check "path=\"/usr/lib:/usr/lib/ocaml\"" in OcamlfindPostInstall

  test "publishes the ocamlfind executable":
    let artifacts = registeredArtifacts("ocamlfindSource")
    check artifacts.mapIt(it.artifactName) == @["ocamlfind"]
    check artifacts[0].packageName == "ocamlfindSource"
    check artifacts[0].kind == dakExecutable
