## Interface and configure-shape tests for the cppcheck source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/cppcheck/repro as cppcheckInterface

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len == 0:
    return @[]
  arg.encodedValue.split("\x1f")

proc configureCacheVars(): seq[string] =
  resetBuildActionRegistry()
  buildCppcheckSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "cmake configure action not found")

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "cppcheckSource source recipe":
  test "pins the 2.22.0 release archive":
    let spec = registeredFetchSpec("cppcheckSource")
    check spec.url == CppcheckSourceUrl
    check spec.url == "https://downloads.sourceforge.net/project/cppcheck/" &
      "cppcheck/2.22/cppcheck-2.22.0.tar.gz"
    check spec.hashHex == CppcheckSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cppcheckSource")
    check versions.len == 1
    check versions[0].version == CppcheckVersion
    check versions[0].sourceRevision == "2.22.0"
    check versions[0].sourceUrl == CppcheckSourceUrl
    check versions[0].sourceRepository == CppcheckSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cppcheckSource") ==
      @CppcheckNativeBuildDeps
    check registeredBuildDeps("cppcheckSource").len == 0
    check registeredRuntimeDeps("cppcheckSource").len == 0

  test "configures the command-line tool only, in Release":
    let vars = configureCacheVars()
    for entry in CppcheckCacheVars:
      check entry in vars
    check "CMAKE_BUILD_TYPE=Release" in vars
    check "BUILD_GUI=OFF" in vars
    check "BUILD_SHARED_LIBS=OFF" in vars
    check "USE_BUNDLED_TINYXML2=ON" in vars
    check "USE_MATCHCOMPILER=On" in vars
    check "DISABLE_DMAKE=ON" in vars
    # "Auto" would let a Boost on the build host change the build.
    check "USE_BOOST=Off" in vars
    check not vars.anyIt(it.startsWith("USE_BOOST=Auto"))

  test "compiles in no data directory":
    let vars = configureCacheVars()
    let filesdir = vars.filterIt(it.startsWith("FILESDIR="))
    check filesdir == @["FILESDIR="]

  test "installs the data files next to the executable":
    check CppcheckDataNextToExecutablePatch.startsWith("sed -i ")
    check CppcheckDataNextToExecutablePatch.endsWith(
      " src/cli/CMakeLists.txt")
    check "DESTINATION \\${FILESDIR_INSTALL}/|" in
      CppcheckDataNextToExecutablePatch
    check "|DESTINATION ${CMAKE_INSTALL_BINDIR}/|" in
      CppcheckDataNextToExecutablePatch

  test "publishes the cppcheck executable":
    let artifacts = registeredArtifacts("cppcheckSource")
    check artifacts.mapIt(it.artifactName) == @["cppcheck"]
    check artifacts[0].packageName == "cppcheckSource"
    check artifacts[0].kind == dakExecutable

suite "cppcheck interface":
  test "is a name-only identity: upstream publishes no Linux binary":
    let pkg = interfaceNamed("cppcheck")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 0
