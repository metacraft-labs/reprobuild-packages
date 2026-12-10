## Contract test for the from-source `umoriaSource` recipe: the release
## pin, the declared dependencies, the CMake cache variables and the source
## edits that add the install rules. It does not replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "a46f68c114d376556f4bba305e33de5156d2a56d76c84364ede2ff2c69685ddc"

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildUmoriaSourcePackage()
  registeredBuildActions()

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in buildActions():
    if action.call.packageName == "cmake":
      return action
  raise newException(ValueError, "cmake configure action not found")

suite "umoriaSource from-source recipe":
  test "pins a git archive of the 5.7.15 release commit":
    let spec = registeredFetchSpec("umoriaSource")
    check spec.packageName == "umoriaSource"
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/dungeons-of-moria/umoria.git"
    check spec.gitRevision == "624a051dd368d19e86cc0c0908d658a7876809b3"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 0

  test "records the release version":
    let versions = registeredVersions("umoriaSource")
    check versions.len == 1
    check versions[0].version == "5.7.15"
    check versions[0].sourceRevision == "v5.7.15"

  test "builds against the catalog's ncurses with CMake":
    check registeredBuildDeps("umoriaSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("umoriaSource") == @["ncurses >=6.0"]
    for tool in ["cmake >=3.16", "ninja >=1.10", "gcc >=11", "sed"]:
      check tool in registeredAuthoredNativeBuildDeps("umoriaSource")

  test "declares the umoria launcher":
    let artifacts = registeredArtifacts("umoriaSource")
    check artifacts.mapIt(it.artifactName) == @["umoria"]
    check artifacts[0].kind == dakExecutable

  test "configures a release build that finds ncursesw and tinfow":
    let configure = configureAction()
    check configure.argValues("cacheVars") ==
      @["CMAKE_BUILD_TYPE=Release", "CURSES_NEED_WIDE=TRUE"]
    check configure.argValues("generator") == @["Ninja"]
    check configure.argValues("srcDir") == @["./src"]

  test "edits the source before configuring":
    # cmake_package emits the patch action only inside a provider, so the
    # recipe passes this list and the test checks the list itself.
    check UmoriaSrcPatches == [UmoriaNoWerrorPatch, UmoriaCompilerPatch,
                               UmoriaSaveBoundsPatch, UmoriaLauncherPatch,
                               UmoriaInstallRulesPatch]
    check "-Wno-error" in UmoriaNoWerrorPatch
    check "MAX_HEIGHT-1][MAX_WIDTH-1]" in UmoriaSaveBoundsPatch
    check "then echo 'CMakeLists.txt still pins g++' >&2; exit 1; fi" in
      UmoriaCompilerPatch

  test "every check in a patch can stop the build":
    # The patches run under `set -e`, which ignores a failure anywhere but
    # in the last command of an `&&` list and never stops on `! cmd`.
    for patch in UmoriaSrcPatches:
      check " && " notin patch
      check "! grep" notin patch

  test "installs the game behind a launcher that runs it from ~/.umoria":
    check "install(TARGETS umoria RUNTIME DESTINATION libexec/umoria)" in
      UmoriaInstallRulesPatch
    check "DESTINATION share/umoria" in UmoriaInstallRulesPatch
    check "DESTINATION bin RENAME umoria" in UmoriaInstallRulesPatch
    check "cd \"$HOME/.umoria\"" in UmoriaLauncherPatch
    check "[ -e scores.dat ] || : > scores.dat" in UmoriaLauncherPatch
    check "exec \"$prefix/libexec/umoria/umoria\" \"$@\"" in UmoriaLauncherPatch
