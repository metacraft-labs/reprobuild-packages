## Contract tests for the ne source recipe and its canonical interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/ne/repro as neInterface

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

proc configureAction(actions: seq[BuildActionDef]): BuildActionDef =
  for action in actions:
    if action.commandStatsId == "autotools_package.configure":
      return action
  raise newException(ValueError, "no configure action")

proc inlineScript(action: BuildActionDef): string =
  let argv = action.argByName("argv").encodedValues()
  if argv.len >= 3: argv[2] else: ""

suite "neSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("neSource")
    check spec.url == NeSourceUrl
    check spec.url == "https://github.com/vigna/ne/archive/refs/tags/3.3.4.tar.gz"
    check spec.hashHex == NeSourceHash
    check spec.hashHex ==
      "6958b5cd051d85dcdebbf45aeed2af077346a58d1d18ad14e1db477ce5519d29"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("neSource")
    check versions.len == 1
    check versions[0].version == NeVersion
    check versions[0].sourceRevision == NeVersion
    check versions[0].sourceUrl == NeSourceUrl
    check versions[0].sourceRepository == NeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("neSource") == @NeNativeBuildDeps
    check registeredBuildDeps("neSource") == @NeBuildDeps
    check registeredRuntimeDeps("neSource") == @NeBuildDeps
    # The command tables are generated from the texinfo manual.
    check "texinfo" in NeNativeBuildDeps
    check "perl" in NeNativeBuildDeps

  test "drives the upstream makefile without a configure step":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in NeMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "stamps the release date, not the build date":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let actions = registeredBuildActions()
    let configure = actions.configureAction()
    check "SOURCE_DATE_EPOCH" in configure.inlineScript()
    check "src/version.pl" in configure.inlineScript()
    var stamped = 0
    for action in actions:
      if action.call.packageName == "make":
        check ("SOURCE_DATE_EPOCH", "1738860744") in action.env
        inc stamped
    check stamped == 2

  test "copies the source tree past its dangling version.texinfo link":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let script = registeredBuildActions().configureAction().inlineScript()
    let removal = script.find("rm -f src/src/version.texinfo;")
    check removal >= 0
    check removal < script.find("cp -aL src/. build/")

  test "fails the build step when the compile fails":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let script = registeredBuildActions().configureAction().inlineScript()
    let chaining = script.find(NeLoudBuildPatch & ";")
    check chaining >= 0
    check chaining < script.find("cp -aL src/. build/")
    check "s/; / \\&\\& /g" in NeLoudBuildPatch

  test "compresses the info manual without a name or time stamp":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let script = registeredBuildActions().configureAction().inlineScript()
    check (NeReproducibleInfoPatch & "; " & NePatchChecks[3] & ";") in script
    check "s/gzip -9 /gzip -9n /" in NeReproducibleInfoPatch

  test "checks the result of every sed patch":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let script = registeredBuildActions().configureAction().inlineScript()
    # Each check directly follows its sed, under set -e, before the copy.
    let copy = script.find("cp -aL src/. build/")
    var sedCount = 0
    for i, patch in NeSrcPatches:
      if patch.startsWith("sed "):
        inc sedCount
        check i + 1 < NeSrcPatches.len
        if i + 1 < NeSrcPatches.len:
          let pair = patch & "; " & NeSrcPatches[i + 1] & ";"
          check NeSrcPatches[i + 1].startsWith("grep -q")
          let at = script.find(pair)
          check at >= 0
          check at < copy
    check sedCount == NePatchChecks.len
    check script.startsWith("set -e; ")

  test "runs make serially":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    # The engine's granted -j overrides MAKEFLAGS; .NOTPARALLEL does not.
    let script = registeredBuildActions().configureAction().inlineScript()
    let serial = script.find(NeSerialMakefilePatch & ";")
    check serial >= 0
    check serial < script.find("cp -aL src/. build/")
    check "printf '\\n.NOTPARALLEL:\\n' >> src/src/makefile" in
      NeSerialMakefilePatch
    var makes = 0
    for action in registeredBuildActions():
      if action.call.packageName == "make":
        check ("MAKEFLAGS", "-j1") in action.env
        inc makes
    check makes == 2

  test "declares the lowercase makefile as the configure step's output":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    let configure = registeredBuildActions().configureAction()
    check "build/makefile" in configure.outputs
    check "build/Makefile" notin configure.outputs

  test "publishes the editor":
    let artifacts = registeredArtifacts("neSource")
    check artifacts.mapIt(it.artifactName) == @["ne"]
    check artifacts[0].packageName == "neSource"
    check artifacts[0].kind == dakExecutable

suite "ne interface":
  test "is declared once, with no prebuilt realization":
    let hits = registeredPackages().filterIt(it.packageName == "ne")
    check hits.len == 1
    check hits[0].tarballProvisioning.len == 0
