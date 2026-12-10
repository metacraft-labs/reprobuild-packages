## The libjodycode from-source recipe and the interface it realizes.
##
## The recipe and `packages/interfaces/libjodycode` describe one package; the
## second suite reads the interface back so a version bump on one side
## without the other fails here rather than at a consumer's resolve.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/libjodycode/repro as libjodycodeInterface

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

suite "libjodycode source recipe":
  test "pins the Codeberg archive of the release tag":
    let spec = registeredFetchSpec("libjodycodeSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://codeberg.org/jbruchon/libjodycode/archive/v4.3.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "c70befd45aabef1718f61dc9aa59051e5f20be6d26e33264fd895fd3507b50a7"
    check spec.extractStrip == 1

    let versions = registeredVersions("libjodycodeSource")
    check versions.len == 1
    check versions[0].version == LibjodycodeVersion
    check versions[0].sourceRevision == "v" & LibjodycodeVersion
    check versions[0].sourceUrl == LibjodycodeSourceUrl
    check versions[0].sourceRepository == LibjodycodeSourceRepository

  test "declares the tools the Makefile runs and the kernel headers":
    check registeredAuthoredNativeBuildDeps("libjodycodeSource") ==
      @LibjodycodeNativeBuildDeps
    check registeredBuildDeps("libjodycodeSource") == @LibjodycodeBuildDeps
    check registeredRuntimeDeps("libjodycodeSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibjodycodeSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check "PREFIX=/usr" in vars
      # The Makefile appends its own flags and the soname to these.
      check not vars.anyIt(it.startsWith("CFLAGS=") or it.startsWith("LDFLAGS="))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "cargo"]

  test "publishes the library":
    let artifacts = registeredArtifacts("libjodycodeSource")
    check artifacts.mapIt(it.artifactName) == @["libjodycode"]
    check artifacts[0].packageName == "libjodycodeSource"
    check artifacts[0].kind == dakLibrary

suite "libjodycode interface":
  test "names the version and library the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "libjodycode")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].libraries.mapIt(it.name) == @["libjodycode"]
      # Upstream publishes no binaries, so the interface pins no archive.
      check hits[0].tarballProvisioning.len == 0
    let versions = registeredVersions("libjodycode")
    check versions.len == 1
    check versions[0].version == LibjodycodeVersion
    check versions[0].sourceRepository == LibjodycodeSourceRepository
