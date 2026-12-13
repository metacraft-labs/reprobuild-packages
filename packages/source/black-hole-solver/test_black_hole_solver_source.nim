## Contract tests for the black-hole-solver source recipe: the pinned
## release, the declared dependency interface, the CMake configuration, the
## source patch and the artifacts.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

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
  buildBlackHoleSolverSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "blackHoleSolverSource source recipe":
  test "pins the 1.14.0 release tarball":
    let spec = registeredFetchSpec("blackHoleSolverSource")
    check spec.url == BlackHoleSolverSourceUrl
    check spec.url.endsWith("/black-hole-solver-" & BlackHoleSolverVersion &
      ".tar.xz")
    check spec.hashHex == BlackHoleSolverSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("blackHoleSolverSource")
    check versions.len == 1
    check versions[0].version == BlackHoleSolverVersion
    check versions[0].sourceRevision == BlackHoleSolverSourceRevision
    check versions[0].sourceUrl == BlackHoleSolverSourceUrl
    check versions[0].sourceRepository == BlackHoleSolverSourceRepository

  test "declares the generators' interpreters and rinutils":
    check registeredAuthoredNativeBuildDeps("blackHoleSolverSource") ==
      @BlackHoleSolverNativeBuildDeps
    # Path::Tiny comes with the interpreter: the build declares the
    # catalog's Perl with modules, never a bare `perl`.
    check "perl-with-modules" in BlackHoleSolverNativeBuildDeps
    for dep in BlackHoleSolverNativeBuildDeps:
      check not dep.startsWith("perl ")
    check registeredBuildDeps("blackHoleSolverSource") ==
      @BlackHoleSolverBuildDeps

  test "configures without the test suite or tcmalloc":
    let cacheVars = configureCacheVars()
    for option in BlackHoleSolverCmakeOptions:
      check option in cacheVars
    check "FCS_WITH_TEST_SUITE=OFF" in cacheVars
    check "FCS_AVOID_TCMALLOC=ON" in cacheVars
    check "CMAKE_INSTALL_LIBDIR=lib" in cacheVars

  test "configures the RPM spec file into the build tree":
    check BlackHoleSolverSrcPatches.len == 2
    let patch = BlackHoleSolverSrcPatches[0]
    check patch.startsWith("sed -i 's|^")
    check patch.endsWith("|' src/CMakeLists.txt")
    check r"\${CMAKE_CURRENT_SOURCE_DIR}/\${CPACK_PACKAGE_NAME}\.spec$|" in
      patch
    check r"|\1${CMAKE_CURRENT_BINARY_DIR}/${CPACK_PACKAGE_NAME}.spec|" in
      patch

  test "runs the configure-time generators in the build tree":
    let patch = BlackHoleSolverSrcPatches[1]
    check patch.startsWith(
      r"sed -i 's|^EXECUTE_PROCESS(COMMAND \${cmd} RESULT_VARIABLE ret)$|")
    check patch.endsWith("|' src/CMakeLists.txt")
    check "RESULT_VARIABLE ret WORKING_DIRECTORY " &
      "\"${CMAKE_CURRENT_BINARY_DIR}\")|" in patch

  test "publishes the shared library and the solver command":
    let artifacts = registeredArtifacts("blackHoleSolverSource")
    check artifacts.len == 2
    check artifacts.allIt(it.packageName == "blackHoleSolverSource")
    check artifacts.anyIt(it.artifactName == "libblack_hole_solver" and
      it.kind == dakLibrary)
    check artifacts.anyIt(it.artifactName == "black-hole-solve" and
      it.kind == dakExecutable)
