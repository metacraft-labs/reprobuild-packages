## Contract tests for the dte source recipe and its canonical interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/dte/repro as dteInterface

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

suite "dteSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("dteSource")
    check spec.url == DteSourceUrl
    check spec.url == "https://craigbarnes.gitlab.io/dist/dte/dte-1.11.1.tar.gz"
    check spec.hashHex == DteSourceHash
    check spec.hashHex ==
      "3d7d0d375fd31906ed436de20161dddc42d97f969a93d22b02aecfc3451e6c39"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dteSource")
    check versions.len == 1
    check versions[0].version == DteVersion
    check versions[0].sourceRevision == "v1.11.1"
    check versions[0].sourceUrl == DteSourceUrl
    check versions[0].sourceRepository == DteSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dteSource") == @DteNativeBuildDeps
    # dte draws the terminal itself: no curses, nothing but libc.
    check registeredBuildDeps("dteSource").len == 0
    check registeredRuntimeDeps("dteSource").len == 0

  test "drives the upstream GNUmakefile without a configure step":
    resetBuildActionRegistry()
    buildDteSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in DteMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "declares GNUmakefile as the configure step's output":
    resetBuildActionRegistry()
    buildDteSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.commandStatsId == "autotools_package.configure":
        check "build/GNUmakefile" in action.outputs
        check "build/Makefile" notin action.outputs
        inc configures
    check configures == 1

  test "publishes the editor":
    let artifacts = registeredArtifacts("dteSource")
    check artifacts.mapIt(it.artifactName) == @["dte"]
    check artifacts[0].packageName == "dteSource"
    check artifacts[0].kind == dakExecutable

suite "dte interface":
  test "offers upstream's static Linux x86_64 build of the same release":
    let hits = registeredPackages().filterIt(it.packageName == "dte")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url ==
      "https://craigbarnes.gitlab.io/dist/dte/dte-1.11.1-linux-x86_64.tar.gz"
    check slice.sha256 ==
      "8e3bd7ca502a0583801afb180017a7e92aa0e390f28836e2bb70c01f57548c09"
    check slice.archiveType == "tar.gz"
    # The archive holds `dte` at its root, beside `docs/`.
    check slice.stripComponents == 0
    check slice.executablePath == "dte"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.packageId == "dte@" & DteVersion
    check slice.lockIdentity == "tarball:dte@1.11.1:linux-x86_64:sha256:" &
      slice.sha256
