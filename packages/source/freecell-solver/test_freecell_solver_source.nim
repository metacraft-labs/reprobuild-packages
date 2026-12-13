## Contract tests for the freecell-solver source recipe: the pinned release,
## the declared dependency interface, the CMake configuration, the source
## patch and the artifacts.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

when defined(reproProviderMode) and defined(linux):
  import std/os
  import repro_core/ambient_execution

  proc applyPatch(patch: string; lines: openArray[string]):
      tuple[code: int, lines: seq[string]] =
    ## Runs `patch` the way the build does, from the directory above `src`,
    ## on a `src/CMakeLists.txt` holding `lines`.
    let root = getTempDir() / ("repro-freecell-patch-" &
      $getCurrentProcessId())
    doAssert not dirExists(root)
    createDir(root / "src")
    defer: removeDir(root)
    writeFile(root / "src/CMakeLists.txt", lines.join("\n") & "\n")
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    let run = uncontrolledExecCmdEx(quoteShellCommand(
      @[shellPath, "-ec", patch]), workingDir = root)
    result.code = run.exitCode
    result.lines = readFile(root / "src/CMakeLists.txt").strip(
      leading = false, chars = {'\n'}).split('\n')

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
  resetBuildActionRegistry()
  buildFreecellSolverSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "freecellSolverSource source recipe":
  test "pins the 6.16.0 release tarball":
    let spec = registeredFetchSpec("freecellSolverSource")
    check spec.url == FreecellSolverSourceUrl
    check spec.url.endsWith("/freecell-solver-" & FreecellSolverVersion &
      ".tar.xz")
    check spec.hashHex == FreecellSolverSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("freecellSolverSource")
    check versions.len == 1
    check versions[0].version == FreecellSolverVersion
    check versions[0].sourceRevision == FreecellSolverSourceRevision
    check versions[0].sourceUrl == FreecellSolverSourceUrl
    check versions[0].sourceRepository == FreecellSolverSourceRepository

  test "declares the generators' tools, rinutils and gmp":
    check registeredAuthoredNativeBuildDeps("freecellSolverSource") ==
      @FreecellSolverNativeBuildDeps
    check "gperf >=3.0" in FreecellSolverNativeBuildDeps
    # The generators' Perl modules come with the interpreter: the build
    # declares the catalog's Perl with modules, never a bare `perl`.
    check "perl-with-modules" in FreecellSolverNativeBuildDeps
    for dep in FreecellSolverNativeBuildDeps:
      check not dep.startsWith("perl ")
    check registeredBuildDeps("freecellSolverSource") ==
      @FreecellSolverBuildDeps
    check registeredRuntimeDeps("freecellSolverSource") ==
      @FreecellSolverRuntimeDeps

  test "configures as Nixpkgs does, without tcmalloc":
    let cacheVars = configureCacheVars()
    for option in FreecellSolverCmakeOptions:
      check option in cacheVars
    check "FCS_WITH_TEST_SUITE=OFF" in cacheVars
    check "BUILD_STATIC_LIBRARY=OFF" in cacheVars
    check "FCS_AVOID_TCMALLOC=ON" in cacheVars
    check "CMAKE_INSTALL_LIBDIR=lib" in cacheVars

  test "asks for the test boards' Python modules only with the test suite":
    check FreecellSolverSrcPatches.len == 5
    let patch = FreecellSolverSrcPatches[0]
    check patch.startsWith("sed -i 's/^")
    check patch.endsWith("/' src/CMakeLists.txt")
    check ("^" & FreecellSolverPythonModuleCheck & "$/") in patch
    check ("/" & FreecellSolverTestOnlyPythonModuleCheck & "/'") in patch
    check FreecellSolverTestOnlyPythonModuleCheck.startsWith(
      "IF (FCS_WITH_TEST_SUITE AND NOT ")

  test "writes the spec file and fc-solve.txt into the build tree":
    let spec = FreecellSolverSrcPatches[1]
    check spec.startsWith("sed -i 's|^")
    check spec.endsWith("|' src/CMakeLists.txt")
    check r"\${CMAKE_CURRENT_SOURCE_DIR}/\${CPACK_PACKAGE_NAME}\.spec$|" in
      spec
    check r"|\1${CMAKE_CURRENT_BINARY_DIR}/${CPACK_PACKAGE_NAME}.spec|" in
      spec
    let manText = FreecellSolverSrcPatches[2]
    check manText.startsWith(
      r"sed -i 's|\${CMAKE_CURRENT_SOURCE_DIR}/\${_fc_solve_txt}|")
    check manText.endsWith(
      r"|${CMAKE_CURRENT_BINARY_DIR}/${_fc_solve_txt}|g' src/CMakeLists.txt")

  test "runs the configure-time table generator in the build tree":
    let patch = FreecellSolverSrcPatches[3]
    check patch.startsWith(r"sed -i 's|^EXECUTE_PROCESS(COMMAND \${_cmd} " &
      r"RESULT_VARIABLE _retcode)$|")
    check patch.endsWith("|' src/CMakeLists.txt")
    check "RESULT_VARIABLE _retcode WORKING_DIRECTORY " &
      "\"${CMAKE_CURRENT_BINARY_DIR}\")|" in patch

  when defined(reproProviderMode) and defined(linux):
    test "runs the fc-solve.txt generator with the Perl CMake found":
      # Every line of upstream's 6.16.0 CMakeLists.txt that starts `perl`
      # by name: the `fc-solve.txt` rule, the test suite's two rules and
      # the benchmark's. Then a generator that already runs the Perl CMake
      # found.
      let lines = [
        "ADD_CUSTOM_COMMAND(",
        "    OUTPUT \"${CMAKE_CURRENT_SOURCE_DIR}/${_fc_solve_txt}\"",
        "    COMMAND \"perl\"",
        "    ARGS \"${CMAKE_CURRENT_SOURCE_DIR}/scripts/gen-man-page.pl\"",
        "        COMMAND \"perl\" \"${CMAKE_CURRENT_SOURCE_DIR}/run-tests.pl\"",
        "        \"perl\" \"${CMAKE_CURRENT_SOURCE_DIR}/run-tests.pl\"",
        "    COMMAND perl \"${CMAKE_CURRENT_SOURCE_DIR}/../scripts/" &
          "time-fcs.pl\" \"DUMPS-*/*\"",
        "    COMMAND \"${PERL_EXECUTABLE}\" \"${MOVE_FUNCS_GEN}\"",
      ]
      let patched = applyPatch(FreecellSolverSrcPatches[4], lines)
      check patched.code == 0
      var expected = @lines
      expected[2] = "    COMMAND \"${PERL_EXECUTABLE}\""
      check patched.lines == expected

  test "publishes the shared library and fc-solve":
    let artifacts = registeredArtifacts("freecellSolverSource")
    check artifacts.len == 2
    check artifacts.allIt(it.packageName == "freecellSolverSource")
    check artifacts.anyIt(it.artifactName == "libfreecell-solver" and
      it.kind == dakLibrary)
    check artifacts.anyIt(it.artifactName == "fc-solve" and
      it.kind == dakExecutable)
