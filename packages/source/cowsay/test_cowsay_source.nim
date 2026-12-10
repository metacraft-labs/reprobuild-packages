## Contract tests for the cowsay source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/cowsay/repro as cowsayInterface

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

suite "cowsaySource source recipe":
  test "pins the cowsay-org 3.8.4 tag archive":
    let spec = registeredFetchSpec("cowsaySource")
    check spec.kind == dfkTarball
    check spec.url == CowsaySourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CowsaySourceSha256
    check spec.extractStrip == 1
    # The mirror copy is named after the release it holds.
    check spec.url.endsWith("/cowsay-" & CowsayVersion & ".tar.gz")
    check CowsayUpstreamArchiveUrl ==
      "https://github.com/cowsay-org/cowsay/archive/refs/tags/v3.8.4.tar.gz"

    let versions = registeredVersions("cowsaySource")
    check versions.len == 1
    check versions[0].version == CowsayVersion
    check versions[0].sourceRevision == "v3.8.4"
    check versions[0].sourceUrl == CowsaySourceUrl
    check versions[0].sourceRepository == CowsayRepository

  test "declares the install tools and Perl only at run time":
    check registeredAuthoredNativeBuildDeps("cowsaySource") ==
      @CowsayNativeBuildDeps
    check registeredBuildDeps("cowsaySource").len == 0
    check registeredRuntimeDeps("cowsaySource") == @CowsayRuntimeDeps
    # Nothing is compiled: a C toolchain here would be an undeclared change
    # in what the recipe builds.
    for dep in registeredNativeBuildDeps("cowsaySource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("perl")

  test "runs upstream's Makefile without a configure step":
    resetBuildActionRegistry()
    buildCowsaySourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      check "prefix=/usr" in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["cmake", "meson", "gcc"]

  test "exports the two commands the interface declares":
    let artifacts = registeredArtifacts("cowsaySource")
    check artifacts.mapIt(it.artifactName) == @["cowsay", "cowthink"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "cowsaySource"

    discard cowsayInterface.cowsay
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "cowsay":
        found = true
        check pkg.executables.mapIt(it.exportName) ==
          artifacts.mapIt(it.artifactName)
        check pkg.libraries.len == 0
    check found
