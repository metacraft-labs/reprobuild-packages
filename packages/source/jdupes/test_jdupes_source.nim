## The jdupes from-source recipe and the interface it realizes.
##
## The recipe and `packages/interfaces/jdupes` describe one package; the last
## suite reads the interface back so a version bump on one side without the
## other fails here rather than at a consumer's resolve.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/jdupes/repro as jdupesInterface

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

proc makeVarsByTarget(): seq[(seq[string], seq[string])] =
  ## Each make action's targets and variables, from a fresh registration.
  resetBuildActionRegistry()
  buildJdupesSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add((action.argByName("targets").encodedValues(),
        action.argByName("vars").encodedValues()))

suite "jdupes source recipe":
  test "pins the Codeberg archive of the release tag":
    let spec = registeredFetchSpec("jdupesSource")
    check spec.kind == dfkTarball
    check spec.url == "https://codeberg.org/jbruchon/jdupes/archive/v1.31.3.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "3f76188082330cc28d37788377f0ed06b0ba181fcd4d88827a59f26a0c396168"
    check spec.extractStrip == 1

    let versions = registeredVersions("jdupesSource")
    check versions.len == 1
    check versions[0].version == JdupesVersion
    check versions[0].sourceRevision == "v" & JdupesVersion
    check versions[0].sourceUrl == JdupesSourceUrl
    check versions[0].sourceRepository == JdupesSourceRepository

  test "links the catalog's libjodycode at the version the release needs":
    check registeredAuthoredNativeBuildDeps("jdupesSource") ==
      @JdupesNativeBuildDeps
    check registeredBuildDeps("jdupesSource") == @JdupesBuildDeps
    check registeredRuntimeDeps("jdupesSource") == @JdupesRuntimeDeps

  test "publishes the single command":
    let artifacts = registeredArtifacts("jdupesSource")
    check artifacts.mapIt(it.artifactName) == @["jdupes"]
    check artifacts[0].packageName == "jdupesSource"
    check artifacts[0].kind == dakExecutable

  test "drives the upstream Makefile with nixpkgs' flags by default":
    var builds, installs = 0
    for (targets, vars) in makeVarsByTarget():
      for value in JdupesBaseMakeVars:
        check value in vars
      for value in JdupesDedupeMakeVars:
        check value in vars
      for value in JdupesHardenMakeVars:
        check value in vars
      check "DISABLE_DEDUPE=1" notin vars
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "removes the test tree whose symlinks loop before the copy":
    check JdupesSourcePatches == ["rm -rf ./src/testdir"]
    resetBuildActionRegistry()
    buildJdupesSourcePackage()
    var copies = 0
    for action in registeredBuildActions():
      for arg in action.call.arguments:
        if "cp -aL" in arg.encodedValue:
          inc copies
          let script = arg.encodedValue
          check "rm -rf ./src/testdir" in script
          check script.find("rm -rf ./src/testdir") < script.find("cp -aL")
    check copies >= 1

suite "jdupes options":
  test "both options are registered and default to nixpkgs' choice":
    check JdupesDedupeConfigKey in registeredConfigKeys()
    check JdupesHardenConfigKey in registeredConfigKeys()
    check readConfigurable[bool](JdupesDedupeConfigKey)
    check readConfigurable[bool](JdupesHardenConfigKey)
    check jdupesConfiguredMakeVars() == jdupesMakeVars(true, true)

  test "turning dedupe off disables upstream's Linux default":
    setConfigurable[bool](JdupesDedupeConfigKey, false)
    try:
      for (targets, vars) in makeVarsByTarget():
        check "DISABLE_DEDUPE=1" in vars
        check "ENABLE_DEDUPE=1" notin vars
        check "STATIC_DEDUPE_H=1" notin vars
        check "HARDEN=1" in vars
    finally:
      resetConfigurable(JdupesDedupeConfigKey)
    check jdupesConfiguredMakeVars() == jdupesMakeVars(true, true)

  test "turning harden off drops the hardening flags only":
    setConfigurable[bool](JdupesHardenConfigKey, false)
    try:
      for (targets, vars) in makeVarsByTarget():
        check "HARDEN=1" notin vars
        check "ENABLE_DEDUPE=1" in vars
    finally:
      resetConfigurable(JdupesHardenConfigKey)

suite "jdupes interface":
  test "names the version and command the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "jdupes")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].executables.mapIt(it.exportName) == @["jdupes"]
      check hits[0].tarballProvisioning.len == 0
    let versions = registeredVersions("jdupes")
    check versions.len == 1
    check versions[0].version == JdupesVersion
    check versions[0].sourceRepository == JdupesSourceRepository
