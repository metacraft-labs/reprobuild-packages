## Contract tests for the fortune-mod source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/fortune-mod/repro" as fortuneModInterface

when defined(reproProviderMode):
  import std/os
  import repro_core

# Where the installed `fortune` must look for quotations. Upstream derives
# these from the install prefix, which is the build's staging tree.
const ExpectedDirectoryVars = [
  "COOKIEDIR=/usr/share/games/fortunes",
  "OCOOKIEDIR=/usr/share/games/fortunes/off",
  "LOCALDIR=/usr/local/share/games/fortunes",
  "LOCALODIR=/usr/local/share/games/fortunes/off",
]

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

  test "fortune looks for quotations under /usr, not in the build tree":
    resetBuildActionRegistry()
    buildFortuneModSourcePackage()
    let cacheVars = configureCacheVars()
    for expected in ExpectedDirectoryVars:
      check expected in cacheVars

  test "turning the option on builds the offensive set":
    # The build is registered once per process (above), so this checks the
    # helpers the build block passes the option to.
    check fortuneModCmakeOptions(offensiveRequested()) ==
      @ExpectedDirectoryVars & @["NO_OFFENSIVE=ON"]
    setConfigurable[bool](FortuneModOffensiveConfigKey, true)
    try:
      check offensiveRequested()
      check fortuneModCmakeOptions(offensiveRequested()) ==
        @ExpectedDirectoryVars
      check FortuneModMenWomenPatch notin
        fortuneModSourcePatches(offensiveRequested())
    finally:
      resetConfigurable(FortuneModOffensiveConfigKey)
    check not offensiveRequested()

  test "the source adjustments install fortune to bin and keep the pages":
    for offensive in [false, true]:
      let patches = fortuneModSourcePatches(offensive)
      check patches[0 .. 5] == @[
        FortuneModBinDirPatch,
        FortuneModManPagePatch,
        FortuneModRulesOfAcquisitionPatch,
        FortuneModCookieInstallPatch,
        FortuneModOffensiveInstallPatch,
        FortuneModUnstrByteOrderPatch,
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

  when defined(reproProviderMode):
    proc emittedActions(): seq[BuildActionDef] =
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "fortuneModSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(
        packageName: "fortuneModSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildFortuneModSourcePackage(), includeDefault = false)
      for node in fragment.nodes:
        if node.kind == gnkAction:
          result.add(decodeBuildActionPayload(toBytes(node.payload)))

    proc dependsOn(actions: seq[BuildActionDef];
                   fromId, toId: string): bool =
      var pending = @[fromId]
      var seen: seq[string]
      while pending.len > 0:
        let id = pending.pop()
        if id == toId:
          return true
        if id in seen:
          continue
        seen.add(id)
        for action in actions:
          if action.id == id:
            pending.add(action.deps)

    test "the registered patch step runs every adjustment before configure":
      let actions = emittedActions()
      let patches = actions.filterIt(it.id == "cmake-patch-fortuneModSource")
      require patches.len == 1
      let argv = patches[0].argByName("argv").encodedValues()
      require argv.len == 3
      check argv[0 .. 1] == @["sh", "-c"]
      let script = argv[2]
      var at = 0
      for adjustment in fortuneModSourcePatches(offensive = false):
        let found = script.find(adjustment, at)
        check found >= at
        if found >= 0:
          at = found + adjustment.len
      # The rules that install the databases name prefix-relative
      # directories, and `unstr` converts the table header it reads.
      check "DESTINATION \"share/games/fortunes\"|' " &
        "src/datfiles/CMakeLists.txt" in script
      check "DESTINATION \"share/games/fortunes/off\"|' " &
        "src/datfiles/off/CMakeLists.txt" in script
      check "tbl.str_flags = ntohl(tbl.str_flags);" in script
      check "tbl.str_numstr = ntohl(tbl.str_numstr);" in script
      for tool in ["sh", "sed", "grep"]:
        let index = patches[0].toolIdentityRefs.find(tool)
        check index >= 0
        if index >= 0:
          check patches[0].toolIdentityRefKinds[index] == tirkNative

      let configures = actions.filterIt(it.call.packageName == "cmake" and
        it.call.subcommand == "configure")
      require configures.len == 1
      check actions.dependsOn(configures[0].id,
        "cmake-patch-fortuneModSource")

    test "the registered configure keeps the quotation paths out of staging":
      let configures = emittedActions().filterIt(
        it.call.packageName == "cmake" and it.call.subcommand == "configure")
      require configures.len == 1
      let cacheVars = configures[0].argByName("cacheVars").encodedValues()
      for expected in ExpectedDirectoryVars:
        check expected in cacheVars
      # Installation still goes to the staging tree under the build
      # directory; only the directories compiled into `fortune` differ.
      let prefixes = cacheVars.filterIt(it.startsWith("CMAKE_INSTALL_PREFIX="))
      require prefixes.len == 1
      let staging = prefixes[0]["CMAKE_INSTALL_PREFIX=".len .. ^1]
      check staging.startsWith(currentSourcePath.parentDir)
      for entry in cacheVars:
        if entry.split('=')[0] in
            ["COOKIEDIR", "OCOOKIEDIR", "LOCALDIR", "LOCALODIR"]:
          check staging notin entry
