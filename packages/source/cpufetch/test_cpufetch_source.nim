## Interface and graph-shape tests for the cpufetch source recipe.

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

proc sourcePrepScript(): string =
  ## The `sh -c` script of the step that patches and copies the source.
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      let argv = action.argByName("argv").encodedValues()
      check argv.len == 3
      return argv[^1]
  raise newException(ValueError, "the source preparation step is missing")

suite "cpufetchSource source recipe":
  test "pins the tag archive by the digests Fedora and Debian record":
    let spec = registeredFetchSpec("cpufetchSource")
    check spec.kind == dfkTarball
    check spec.url == CpufetchSourceUrl
    # The lookaside URL names the file by Fedora's SHA-512.
    check spec.url.startsWith(
      "https://src.fedoraproject.org/repo/pkgs/rpms/cpufetch/")
    check spec.url.endsWith("/sha512/" & CpufetchSourceSha512 &
      "/cpufetch-v1.07.tar.gz")
    check CpufetchSourceSha512.len == 128
    check spec.hashHex == CpufetchSourceHash
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("cpufetchSource")
    check versions.len == 1
    check versions[0].version == CpufetchVersion
    check versions[0].sourceRevision == "v1.07"
    check versions[0].sourceUrl == CpufetchSourceUrl
    check versions[0].sourceRepository == CpufetchSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cpufetchSource") ==
      @CpufetchNativeBuildDeps
    check registeredBuildDeps("cpufetchSource").len == 0
    check registeredRuntimeDeps("cpufetchSource").len == 0

  test "replaces the Makefile's git describe before the build":
    resetBuildActionRegistry()
    buildCpufetchSourcePackage()
    let script = sourcePrepScript()
    check script.startsWith("set -e; ")
    for patch in CpufetchSourcePatches:
      check (patch & "; ") in script
    check "\\tGIT_VERSION := \"\"/' ./src/Makefile; " in script
    # The patches run before the tree is copied to the build directory.
    check script.find("GIT_VERSION") < script.find("cp -aL ")

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildCpufetchSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check "CC=gcc" in vars
      # The version comes from the patched Makefile, not the command line.
      check not vars.anyIt(it.startsWith("GIT_VERSION"))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the program":
    let artifacts = registeredArtifacts("cpufetchSource")
    check artifacts.mapIt(it.artifactName) == @["cpufetch"]
    check artifacts[0].packageName == "cpufetchSource"
    check artifacts[0].kind == dakExecutable
