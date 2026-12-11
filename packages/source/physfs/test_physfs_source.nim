## Interface and graph-shape tests for the PhysicsFS source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/physfs/repro" as physfsInterface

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

proc cmakeActions(subcommand: string): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == subcommand:
      result.add(action)

suite "physfsSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("physfsSource")
    check spec.url == PhysfsSourceUrl
    check spec.url.endsWith("libphysfs_" & PhysfsVersion & ".orig.tar.gz")
    # The permanent snapshot copy, not the pool that drops old versions.
    check spec.url.startsWith("https://snapshot.debian.org/archive/debian/")
    check spec.hashHex == PhysfsSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("physfsSource")
    check versions.len == 1
    check versions[0].version == PhysfsVersion
    check versions[0].sourceRevision == "release-" & PhysfsVersion
    check versions[0].sourceUrl == PhysfsSourceUrl
    check versions[0].sourceRepository == PhysfsSourceRepository

  test "declares the CMake toolchain and no link dependencies":
    check registeredAuthoredNativeBuildDeps("physfsSource") ==
      @PhysfsNativeBuildDeps
    check registeredBuildDeps("physfsSource").len == 0
    check registeredRuntimeDeps("physfsSource").len == 0

  test "configures upstream's CMake project without the docs and test shell":
    resetBuildActionRegistry()
    buildPhysfsSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in PhysfsCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("PHYSFS_BUILD_DOCS=OFF"))
    check cacheVars.anyIt(it.endsWith("PHYSFS_BUILD_TEST=OFF"))
    check cacheVars.anyIt(it.endsWith("CMAKE_BUILD_TYPE=Release"))
    check cacheVars.allIt(not it.contains("PHYSFS_ARCHIVE_"))
    check configures[0].argByName("generator").encodedValue == "Ninja"
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "make"]

  test "raises the CMake policy floor CMake 4 requires":
    check PhysfsSrcPatches.len == 1
    check PhysfsSrcPatches[0].contains("cmake_minimum_required")
    check PhysfsSrcPatches[0].contains("VERSION 3.5")
    check PhysfsSrcPatches[0].startsWith("sed -i ")
    check PhysfsSrcPatches[0].endsWith("src/CMakeLists.txt")
    check "sed" in registeredAuthoredNativeBuildDeps("physfsSource")

  test "publishes the library alone":
    let artifacts = registeredArtifacts("physfsSource")
    check artifacts.mapIt(it.artifactName) == @["physfs"]
    check artifacts[0].kind == dakLibrary
    check artifacts[0].packageName == "physfsSource"

  test "the canonical interface names the same library":
    discard physfsInterface.physfs
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "physfs":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["physfs"]
        check pkg.libraries[0].kind == lkBoth
        let versions = registeredVersions("physfs")
        check versions.len == 1
        check versions[0].version == PhysfsVersion
        check versions[0].sourceRepository == PhysfsSourceRepository
    check found
