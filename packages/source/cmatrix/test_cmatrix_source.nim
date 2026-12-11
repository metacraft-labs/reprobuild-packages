## Contract tests for the cmatrix source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/cmatrix/repro as cmatrixInterface

when defined(reproProviderMode):
  import std/os
  import repro_core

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

proc cmakeConfigureActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      result.add(action)

suite "cmatrixSource source recipe":
  test "pins Debian's copy of the v2.0 tag archive":
    let spec = registeredFetchSpec("cmatrixSource")
    check spec.kind == dfkTarball
    check spec.url == CmatrixSourceUrl
    check spec.url ==
      "https://deb.debian.org/debian/pool/main/c/cmatrix/" &
        "cmatrix_2.0.orig.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CmatrixSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("cmatrixSource")
    check versions.len == 1
    check versions[0].version == CmatrixVersion
    check versions[0].sourceRevision == CmatrixTag
    check versions[0].sourceUrl == CmatrixSourceUrl
    check versions[0].sourceRepository == CmatrixRepository

  test "builds with CMake against the catalog's ncurses":
    check registeredAuthoredNativeBuildDeps("cmatrixSource") ==
      @CmatrixNativeBuildDeps
    check registeredBuildDeps("cmatrixSource") == @["ncurses"]
    check registeredRuntimeDeps("cmatrixSource") == @["ncurses"]
    # The CMake build needs no autoreconf.
    for dep in registeredAuthoredNativeBuildDeps("cmatrixSource"):
      check not dep.startsWith("autoconf")
      check not dep.startsWith("automake")

  test "configures once, accepted by CMake 4":
    resetBuildActionRegistry()
    buildCmatrixSourcePackage()
    let configures = cmakeConfigureActions()
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in CmatrixCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))

  test "links the wide ncurses libraries and enables the probed features":
    check "src/CMakeLists.txt" in CmatrixCursesPatch
    check "/^find_package(Curses)$/d" in CmatrixCursesPatch
    check "target_link_libraries(cmatrix ncursesw tinfow)" in
      CmatrixCursesPatch
    for feature in ["HAVE_USE_DEFAULT_COLORS", "HAVE_RESIZETERM",
                    "HAVE_WRESIZE"]:
      check ("-D" & feature) in CmatrixCursesPatch
    check CmatrixSourceDateEpoch == "1553697388"

  test "publishes the cmatrix command the interface declares":
    let artifacts = registeredArtifacts("cmatrixSource")
    check artifacts.mapIt(it.artifactName) == @["cmatrix"]
    check artifacts[0].kind == dakExecutable

    discard cmatrixInterface.cmatrix
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "cmatrix":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["cmatrix"]
        check pkg.libraries.len == 0
    check found

  when defined(reproProviderMode):
    proc emittedActions(): seq[BuildActionDef] =
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "cmatrixSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(
        packageName: "cmatrixSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildCmatrixSourcePackage(), includeDefault = false)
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

    test "the registered patch step switches to wide ncurses before configure":
      let actions = emittedActions()
      let patches = actions.filterIt(it.id == "cmake-patch-cmatrixSource")
      require patches.len == 1
      let argv = patches[0].argByName("argv").encodedValues()
      require argv.len == 3
      check argv[0 .. 1] == @["sh", "-c"]
      let script = argv[2]
      check CmatrixCursesPatch in script
      check "target_link_libraries(cmatrix ncursesw tinfow)" in script
      for feature in ["HAVE_USE_DEFAULT_COLORS", "HAVE_RESIZETERM",
                      "HAVE_WRESIZE"]:
        check ("-D" & feature) in script
      for tool in ["sh", "sed"]:
        let index = patches[0].toolIdentityRefs.find(tool)
        check index >= 0
        if index >= 0:
          check patches[0].toolIdentityRefKinds[index] == tirkNative

      let configures = actions.filterIt(it.call.packageName == "cmake" and
        it.call.subcommand == "configure")
      require configures.len == 1
      check actions.dependsOn(configures[0].id, "cmake-patch-cmatrixSource")
