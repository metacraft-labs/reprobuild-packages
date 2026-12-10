## Contract and graph-shape tests for the zpaq source recipe.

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

suite "zpaqSource source recipe":
  test "pins upstream's release zip as one file":
    let spec = registeredFetchSpec("zpaqSource")
    check spec.url == ZpaqSourceUrl
    check spec.url.startsWith("https://mattmahoney.net/dc/")
    check spec.hashHex == ZpaqSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkDataFile

    let versions = registeredVersions("zpaqSource")
    check versions.len == 1
    check versions[0].version == ZpaqVersion
    check versions[0].sourceRevision == ZpaqVersion

  test "unpacks the zip and drops the Windows executables":
    check ZpaqUnpack[0] == "python3 -m zipfile -e ./src/source ./src"
    check "zpaq.exe" in ZpaqUnpack[1]
    check "zpaq64.exe" in ZpaqUnpack[1]

  test "overrides -march=native with nixpkgs' flags":
    let vars = zpaqMakeVars()
    check "CXXFLAGS=-O3 -DNDEBUG" in vars
    check "PREFIX=/usr" in vars
    check not vars.anyIt("march" in it)
    when defined(amd64) or defined(i386):
      check not vars.anyIt(it.startsWith("CPPFLAGS="))
    else:
      check "CPPFLAGS=-Dunix -DNOJIT" in vars

  test "drives upstream's Makefile with the same variables":
    resetBuildActionRegistry()
    buildZpaqSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in zpaqMakeVars():
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "declares the unpacker, the C++ compiler and pod2man's perl":
    let deps = registeredNativeBuildDeps("zpaqSource")
    for tool in ["make", "gcc >=11", "python3 >=3.8", "perl"]:
      check tool in deps
    check registeredBuildDeps("zpaqSource").len == 0

  test "publishes the zpaq command":
    let artifacts = registeredArtifacts("zpaqSource")
    check artifacts.mapIt(it.artifactName) == @["zpaq"]
    check artifacts[0].kind == dakExecutable
