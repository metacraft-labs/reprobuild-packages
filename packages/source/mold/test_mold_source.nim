## Interface and configure-shape tests for the mold source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/mold/repro as moldInterface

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
  buildMoldSourcePackage()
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

suite "moldSource source recipe":
  test "pins the v2.42.1 tag archive":
    let spec = registeredFetchSpec("moldSource")
    check spec.url == MoldSourceUrl
    check spec.url ==
      "https://github.com/rui314/mold/archive/refs/tags/v2.42.1.tar.gz"
    check spec.hashHex == MoldSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("moldSource")
    check versions.len == 1
    check versions[0].version == MoldVersion
    check versions[0].sourceRevision == "v2.42.1"
    check versions[0].sourceUrl == MoldSourceUrl
    check versions[0].sourceRepository == MoldSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("moldSource") ==
      @MoldNativeBuildDeps
    check registeredBuildDeps("moldSource") == @MoldBuildDeps
    check registeredRuntimeDeps("moldSource") == @MoldBuildDeps

  test "links the catalog's zlib and zstd, never the bundled copies":
    let vars = configureCacheVars()
    for entry in MoldCacheVars:
      check entry in vars
    # Mostly-static mode forces the bundled zlib, zstd and BLAKE3.
    check "MOLD_MOSTLY_STATIC=OFF" in vars
    check MoldDropBundledLibrariesPatch ==
      "rm -rf src/third-party/zlib src/third-party/zstd"

  test "uses its vendored mimalloc, TBB and BLAKE3":
    let vars = configureCacheVars()
    check "MOLD_USE_MIMALLOC=ON" in vars
    check "MOLD_USE_SYSTEM_MIMALLOC=OFF" in vars
    check "MOLD_USE_SYSTEM_TBB=OFF" in vars
    check "CMAKE_DISABLE_FIND_PACKAGE_BLAKE3=ON" in vars

  test "builds no tests, without LTO, installing under lib":
    let vars = configureCacheVars()
    check "BUILD_TESTING=OFF" in vars
    check "MOLD_LTO=OFF" in vars
    check "CMAKE_BUILD_TYPE=Release" in vars
    check "CMAKE_INSTALL_LIBDIR=lib" in vars

  test "publishes the mold executable":
    let artifacts = registeredArtifacts("moldSource")
    check artifacts.mapIt(it.artifactName) == @["mold"]
    check artifacts[0].packageName == "moldSource"
    check artifacts[0].kind == dakExecutable

suite "mold interface":
  test "realizes upstream's Linux x86_64 build of the same release":
    let pkg = interfaceNamed("mold")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url ==
      "https://github.com/rui314/mold/releases/download/v2.42.1/" &
        "mold-2.42.1-x86_64-linux.tar.gz"
    check MoldVersion in slice.url
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 1
    check slice.executablePath == "bin/mold"
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "mold@" & MoldVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:mold@" & MoldVersion &
      ":linux-x86_64:sha256:" & slice.sha256
