## Contract tests for the multitail source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
import ./repro

proc encodedValues(action: BuildActionDef): seq[string] =
  for arg in action.call.arguments:
    if arg.encodedValue.len > 0:
      result.add(arg.encodedValue.split('\x1f'))

proc cmakeValues(): seq[string] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake":
      result.add(action.encodedValues())

proc setsCacheVar(values: seq[string]; cacheVar: string): bool =
  values.anyIt(it == cacheVar or it == "-D" & cacheVar)

when defined(reproProviderMode):
  import std/os
  import repro_core

  proc emittedActions(): seq[BuildActionDef] =
    ## The actions a provider run emits for this recipe. The source patch
    ## step exists only there, because it needs the recipe's project root.
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "multitailSource", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "multitailSource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot,
      namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildMultitailSourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

suite "multitailSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("multitailSource")
    check spec.url == MultitailSourceUrl
    check spec.url == "https://github.com/folkertvanheusden/multitail/" &
      "archive/refs/tags/7.1.6.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MultitailSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("multitailSource")
    check versions.len == 1
    check versions[0].version == MultitailVersion
    check versions[0].sourceRevision == "7.1.6"
    check versions[0].sourceUrl == MultitailSourceUrl
    check versions[0].sourceRepository == MultitailSourceRepository

  test "declares the build tools and ncurses":
    check registeredAuthoredNativeBuildDeps("multitailSource") ==
      @MultitailNativeBuildDeps
    check registeredBuildDeps("multitailSource") == @MultitailBuildDeps
    check registeredRuntimeDeps("multitailSource") == @MultitailBuildDeps

  when defined(reproProviderMode):
    test "names the release correctly before configuring":
      let actions = emittedActions()
      var patchId = ""
      for action in actions:
        if action.id == "cmake-patch-multitailSource":
          patchId = action.id
          for patch in MultitailSourcePatches:
            check action.encodedValues().anyIt(patch in it)
      require patchId.len > 0
      # The configure step runs after the patch step, directly or through
      # the step that clears the build directory.
      var depsOf: seq[(string, seq[string])]
      for action in actions:
        depsOf.add((action.id, action.deps))
      proc reaches(id, target: string; depth = 0): bool =
        if depth > 8: return false
        for (candidate, deps) in depsOf:
          if candidate == id:
            for dep in deps:
              if dep == target or reaches(dep, target, depth + 1):
                return true
      var configured = false
      for action in actions:
        if action.call.packageName == "cmake":
          configured = true
          check reaches(action.id, patchId)
      check configured

  test "configures the install layout and turns off developer tools":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildMultitailSourcePackage()
    let values = cmakeValues()
    for cacheVar in MultitailFixedCacheVars:
      check values.setsCacheVar(cacheVar)

  test "pins every curses library to the catalog ncurses":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildMultitailSourcePackage()
    let values = cmakeValues()
    let ncurses = sourcePackageInstallRoot("ncurses") & "/usr"
    for cacheVar in [
        "CURSES_INCLUDE_PATH=" & ncurses & "/include",
        "CURSES_INCLUDE_FILE=" & ncurses & "/include/ncurses.h",
        "CURSES_NCURSES_LIBRARY=" & ncurses & "/lib/libncursesw.so",
        "CURSES_EXTRA_LIBRARY=" & ncurses & "/lib/libtinfow.so",
        "CURSES_FORM_LIBRARY=" & ncurses & "/lib/libformw.so",
        "PANEL_LIBRARY=" & ncurses & "/lib/libpanelw.so"]:
      check values.setsCacheVar(cacheVar)

  test "publishes the multitail executable":
    let artifacts = registeredArtifacts("multitailSource")
    check artifacts.mapIt(it.artifactName) == @["multitail"]
    check artifacts[0].kind == dakExecutable
