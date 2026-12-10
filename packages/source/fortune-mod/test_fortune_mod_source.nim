## Contract tests for the fortune-mod source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/fortune-mod/repro" as fortuneModInterface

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

proc configureCacheVars(): seq[string] =
  var found = 0
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      inc found
      result = action.argByName("cacheVars").encodedValues()
  doAssert found == 1, "expected one cmake configure action"

suite "fortuneModSource source recipe":
  test "pins the upstream 3.26.1 release tarball":
    let spec = registeredFetchSpec("fortuneModSource")
    check spec.kind == dfkTarball
    check spec.url == FortuneModSourceUrl
    check spec.url ==
      "https://www.shlomifish.org/open-source/projects/fortune-mod/arcs/" &
        "fortune-mod-3.26.1.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == FortuneModSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("fortuneModSource")
    check versions.len == 1
    check versions[0].version == FortuneModVersion
    check versions[0].sourceRevision == FortuneModTag
    check versions[0].sourceUrl == FortuneModSourceUrl
    check versions[0].sourceRepository == FortuneModRepository

  test "builds against recode and rinutils from the catalog":
    check registeredAuthoredNativeBuildDeps("fortuneModSource") ==
      @FortuneModNativeBuildDeps
    check registeredBuildDeps("fortuneModSource") == @FortuneModBuildDeps
    check registeredRuntimeDeps("fortuneModSource") == @FortuneModRuntimeDeps
    # The DocBook toolchain is not needed: the release ships the pages.
    for dep in registeredAuthoredNativeBuildDeps("fortuneModSource"):
      check not dep.startsWith("libxslt")
      check not dep.startsWith("docbook")

  test "the offensive option is declared and off by default":
    check FortuneModOffensiveConfigKey in registeredConfigKeys()
    check not offensiveRequested()

  test "the default build leaves the offensive set out":
    resetBuildActionRegistry()
    buildFortuneModSourcePackage()
    let cacheVars = configureCacheVars()
    check cacheVars.anyIt(it.endsWith("NO_OFFENSIVE=ON"))
    let patches = fortuneModSourcePatches(offensive = false)
    check FortuneModMenWomenPatch in patches

  test "turning the option on builds the offensive set":
    # The build is registered once per process (above), so this checks the
    # helpers the build block passes the option to.
    check fortuneModCmakeOptions(offensiveRequested()) == @["NO_OFFENSIVE=ON"]
    setConfigurable[bool](FortuneModOffensiveConfigKey, true)
    try:
      check offensiveRequested()
      check fortuneModCmakeOptions(offensiveRequested()).len == 0
      check FortuneModMenWomenPatch notin
        fortuneModSourcePatches(offensiveRequested())
    finally:
      resetConfigurable(FortuneModOffensiveConfigKey)
    check not offensiveRequested()

  test "the source adjustments install fortune to bin and keep the pages":
    for offensive in [false, true]:
      let patches = fortuneModSourcePatches(offensive)
      check patches[0 .. 2] == @[
        FortuneModBinDirPatch,
        FortuneModManPagePatch,
        FortuneModRulesOfAcquisitionPatch,
      ]
    check "\"bin\"" in FortuneModBinDirPatch
    check "_fortune__generate_docbook" in FortuneModManPagePatch
    check "src/datfiles/CMakeLists.txt" in FortuneModRulesOfAcquisitionPatch

  test "publishes the commands the interface declares":
    let artifacts = registeredArtifacts("fortuneModSource")
    check artifacts.mapIt(it.artifactName) == @["fortune", "strfile", "unstr"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable

    discard fortuneModInterface.fortune_mod
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "fortune-mod":
        found = true
        check pkg.executables.mapIt(it.exportName) ==
          @["fortune", "strfile", "unstr"]
        check pkg.libraries.len == 0
    check found
