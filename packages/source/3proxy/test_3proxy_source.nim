## Interface and graph-shape tests for the 3proxy source recipe.

import std/[os, sequtils, sets, strutils, tables, unittest]

when defined(reproProviderMode):
  import repro_core

import repro_project_dsl

import ./repro
import "../../interfaces/3proxy/repro" as threeProxyInterface

const RecipeDir = currentSourcePath().parentDir

proc encodedText(action: BuildActionDef): string =
  ## Every argument value of one action, as a single searchable string.
  for arg in action.call.arguments:
    result.add(arg.encodedValue)
    result.add('\x1f')

proc argv(action: BuildActionDef): seq[string] =
  for arg in action.call.arguments:
    if arg.name == "argv" and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc actionsOfTool(actions: openArray[BuildActionDef];
                   tool: string): seq[BuildActionDef] =
  for action in actions:
    if action.call.packageName == tool:
      result.add(action)

proc configureAction(actions: openArray[BuildActionDef]): BuildActionDef =
  ## The `cmake -S ... -B ...` action: the one that carries the cache
  ## variables.
  for action in actions.actionsOfTool("cmake"):
    if ThreeProxyCmakeOptions.allIt(it in action.encodedText()):
      return action
  raise newException(ValueError, "configure action not found")

proc patchIndex(prefix: string): int =
  ## The position of the one source patch that starts with `prefix`, or -1
  ## when none or several do.
  result = -1
  for i, patch in ThreeProxySrcPatches:
    if patch.startsWith(prefix):
      if result != -1:
        return -1
      result = i

when defined(reproProviderMode):
  proc emittedActions(): seq[BuildActionDef] =
    ## The actions a real invocation plans, with the recipe directory as
    ## the project root: the fetch and patch steps exist only then.
    let package = PackageDef(
      packageName: "threeProxySource", sourceFile: RecipeDir / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "threeProxySource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: RecipeDir,
      namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildThreeProxySourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

  proc runsAfter(byId: Table[string, BuildActionDef];
                 action: BuildActionDef; predecessor: string): bool =
    ## Whether `predecessor` is among the transitive deps of `action`.
    var pending = action.deps
    var seen = initHashSet[string]()
    while pending.len > 0:
      let id = pending.pop()
      if id == predecessor:
        return true
      if id in seen or id notin byId:
        continue
      seen.incl(id)
      pending.add(byId[id].deps)
    false

suite "threeProxySource source recipe":
  test "pins upstream's 1.0.5 source release asset":
    let spec = registeredFetchSpec("threeProxySource")
    check spec.url == ThreeProxySourceUrl
    check spec.url == "https://github.com/3proxy/3proxy/releases/download/" &
      "1.0.5/3proxy-1.0.5.tar.gz"
    check spec.hashHex == ThreeProxySourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("threeProxySource")
    check versions.len == 1
    check versions[0].version == ThreeProxyVersion
    check versions[0].sourceRevision == ThreeProxyVersion
    check versions[0].sourceUrl == ThreeProxySourceUrl
    check versions[0].sourceRepository == ThreeProxySourceRepository

  test "declares the CMake toolchain and the TLS and regex libraries":
    check registeredAuthoredNativeBuildDeps("threeProxySource") ==
      @ThreeProxyNativeBuildDeps
    check registeredBuildDeps("threeProxySource") == @ThreeProxyLibraryDeps
    check registeredRuntimeDeps("threeProxySource") == @ThreeProxyLibraryDeps

  test "configures with CMake and pins the features upstream detects":
    resetBuildActionRegistry()
    buildThreeProxySourcePackage()
    let actions = registeredBuildActions()
    # Plain make and autotools play no part: the CMake project builds it.
    check actions.actionsOfTool("make").len == 0
    check actions.actionsOfTool("cmake").len > 0
    let configured = actions.configureAction().encodedText()
    for feature in ["3PROXY_USE_WOLFSSL=OFF", "3PROXY_USE_PAM=OFF",
                    "3PROXY_USE_ODBC=OFF", "3PROXY_USE_OPENSSL=ON",
                    "3PROXY_USE_PCRE2=ON"]:
      check feature in ThreeProxyCmakeOptions
      check feature in configured

  test "configures for /usr, so configured files name the installed paths":
    resetBuildActionRegistry()
    buildThreeProxySourcePackage()
    let configured = registeredBuildActions().configureAction().encodedText()
    # The recipe's prefix replaces the constructor's staged one at configure
    # time; the install still goes to the staged tree.
    check "CMAKE_INSTALL_PREFIX=/usr" in ThreeProxyCmakeOptions
    check configured.count("CMAKE_INSTALL_PREFIX=") == 1
    check "CMAKE_INSTALL_PREFIX=/usr\x1f" in configured
    # An absolute sysconfdir would install the sample configuration to the
    # build host's /etc.
    check not ThreeProxyCmakeOptions.anyIt(
      it.startsWith("CMAKE_INSTALL_SYSCONFDIR"))

  test "edits every host-side install rule out of upstream's CMakeLists.txt":
    # Every edit is to upstream's top-level CMakeLists.txt, relative to the
    # recipe root, where `src/` is the extracted release.
    let edits = ThreeProxySrcPatches.filterIt(it.startsWith("sed -i "))
    check edits.len == 5
    for edit in edits:
      check edit.endsWith(" src/CMakeLists.txt")
    let joined = edits.join("\n")
    # The counter directory, created at install time.
    check "/install(DIRECTORY DESTINATION \\/opt\\/3proxy)/d" in joined
    # The systemd unit, from the host's pkg-config or else /lib/systemd.
    check "s|if(SYSTEMD_FOUND)|if(TRUE)|" in joined
    check "|set(SYSTEMD_UNIT_DIR lib/systemd/system)|" in joined
    check "s|\"/lib/systemd/system\"|\"lib/systemd/system\"|" in joined
    # The other platforms' service files.
    check "s| /etc/init.d| etc/init.d|" in joined
    check "s| /Library/| Library/|" in joined
    check "s|\"/usr/local/etc/rc.d\"|\"usr/local/etc/rc.d\"|" in joined
    # The postinstall rule (a user and group, and a chown, on the host).
    check "/# Run postinstall only for direct installs/,/^    \")$/d" in joined
    # The sample configuration, to `etc/3proxy` beside `usr`.
    check "|DESTINATION ../etc/3proxy)|" in joined

  test "fails the patch step if a host-side install rule is left":
    let guard = patchIndex("if grep ")
    let copy = patchIndex("cp staged-install-check.cmake ")
    check guard >= 0
    check copy >= 0
    # It reads the edited file: after every edit, before the appended rule.
    for i, patch in ThreeProxySrcPatches:
      if patch.startsWith("sed -i "):
        check i < guard
    check guard < copy
    let command = ThreeProxySrcPatches[guard]
    check command.startsWith(
      "if grep -En 'DESTINATION +/|_DIR \"/|postinstall' src/CMakeLists.txt; " &
      "then ")
    check command.endsWith("; exit 1; fi")

  test "ends the install with a check that every file is in the staged tree":
    let copy = patchIndex("cp staged-install-check.cmake ")
    let append = patchIndex("grep -q repro-staged-install-check ")
    # Copied into the source tree, then appended once, as the last install
    # rule of the top-level directory.
    check copy == ThreeProxySrcPatches.len - 2
    check append == ThreeProxySrcPatches.len - 1
    check ThreeProxySrcPatches[copy].endsWith(
      " src/cmake/repro-staged-install-check.cmake")
    check ThreeProxySrcPatches[append] ==
      "grep -q repro-staged-install-check src/CMakeLists.txt || " &
      "printf '%s\\n' 'install(SCRIPT \"${CMAKE_CURRENT_SOURCE_DIR}/cmake/" &
      "repro-staged-install-check.cmake\")' >> src/CMakeLists.txt"

    let stagedCheck = readFile(RecipeDir / "staged-install-check.cmake")
    # The staged tree is the parent of the install prefix (`<tree>/usr`).
    check ("get_filename_component(_repro_stage \"${CMAKE_INSTALL_PREFIX}/..\" " &
      "ABSOLUTE)") in stagedCheck
    check "foreach(_repro_file IN LISTS CMAKE_INSTALL_MANIFEST_FILES)" in
      stagedCheck
    check "string(FIND \"${_repro_path}\" \"${_repro_stage}/\" _repro_at)" in
      stagedCheck
    check "if(NOT _repro_at EQUAL 0)" in stagedCheck
    # Both the empty manifest and a file outside the tree fail the build.
    check stagedCheck.count("message(FATAL_ERROR") == 2
    check "if(_repro_count EQUAL 0)" in stagedCheck
    check "if(_repro_outside)" in stagedCheck

  test "publishes the commands the interface declares":
    discard threeProxyInterface.pkg_3proxy
    let artifacts = registeredArtifacts("threeProxySource")
    check artifacts.mapIt(it.artifactName) == @ThreeProxyExecutables
    check artifacts.allIt(it.kind == dakExecutable)

    let declared = registeredArtifacts("3proxy")
    check declared.mapIt(it.artifactName) == @ThreeProxyExecutables
    check declared.allIt(it.kind == dakExecutable)

  when defined(reproProviderMode):
    test "runs the source patches in one step after the fetch, before configure":
      let actions = emittedActions()
      var byId = initTable[string, BuildActionDef]()
      for action in actions:
        byId[action.id] = action
      check "cmake-patch-threeProxySource" in byId
      let patch = byId["cmake-patch-threeProxySource"]
      let stamp = RecipeDir / ".repro" / "build" / "cmake-patch.stamp"
      # All of them, in order, under `set -e`, from the recipe root.
      check patch.argv() == @["sh", "-c", "set -e; " &
        ThreeProxySrcPatches.join("; ") & "; : > \"" & stamp & "\""]
      check patch.deps.len == 1
      check byId[patch.deps[0]].commandStatsId.startsWith(
        "cmake_package.fetch.")
      let configure = actions.configureAction()
      check configure.id != patch.id
      check byId.runsAfter(configure, patch.id)

    test "installs into the staged tree the install check guards":
      let actions = emittedActions()
      let installs = actions.filterIt(
        it.commandStatsId == "cmake_package.install")
      check installs.len == 1
      let script = installs[0].argv()[2]
      # `<tree>/usr`, so the check's `${CMAKE_INSTALL_PREFIX}/..` is
      # `<tree>`: the recipe's own build directory.
      let tree = RecipeDir / ThreeProxyBuildDir / "out"
      check ("\"--install\" \"" & ThreeProxyBuildDir & "\" \"--prefix\" \"" &
        tree / "usr" & "\"") in script
      check "DESTDIR" notin script
