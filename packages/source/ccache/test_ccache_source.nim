## Interface and configure-shape tests for the ccache source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/ccache/repro as ccacheInterface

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
  buildCcacheSourcePackage()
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

suite "ccacheSource source recipe":
  test "pins upstream's v4.14.4 release archive":
    let spec = registeredFetchSpec("ccacheSource")
    check spec.url == CcacheSourceUrl
    check spec.url == "https://github.com/ccache/ccache/releases/download/" &
      "v4.14.4/ccache-4.14.4.tar.gz"
    check spec.hashHex == CcacheSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ccacheSource")
    check versions.len == 1
    check versions[0].version == CcacheVersion
    check versions[0].sourceRevision == "v4.14.4"
    check versions[0].sourceUrl == CcacheSourceUrl
    check versions[0].sourceRepository == CcacheSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ccacheSource") ==
      @CcacheNativeBuildDeps
    check registeredBuildDeps("ccacheSource") == @CcacheBuildDeps
    check registeredRuntimeDeps("ccacheSource") == @CcacheBuildDeps

  test "never downloads a dependency and never uses a host copy":
    let vars = configureCacheVars()
    for entry in CcacheCacheVars:
      check entry in vars
    check "DEPS=LOCAL" in vars
    check not vars.anyIt(it.startsWith("DEPS=AUTO") or
      it.startsWith("DEPS=DOWNLOAD"))
    for dep in ["BLAKE3", "FMT", "TLEXPECTED", "CPPHTTPLIB"]:
      check ("DEP_" & dep & "=BUNDLED") in vars
    check "CCACHE_DEV_MODE=OFF" in vars

  test "keeps Redis off and plain HTTP storage on":
    let vars = configureCacheVars()
    check "REDIS_STORAGE_BACKEND=OFF" in vars
    check "HTTP_STORAGE_BACKEND=ON" in vars

  test "compiles in the /usr install's configuration directories":
    let vars = configureCacheVars()
    check "CMAKE_INSTALL_SYSCONFDIR=/etc" in vars
    check "CMAKE_INSTALL_LIBEXECDIR=/usr/libexec" in vars

  test "publishes the ccache executable":
    let artifacts = registeredArtifacts("ccacheSource")
    check artifacts.mapIt(it.artifactName) == @["ccache"]
    check artifacts[0].packageName == "ccacheSource"
    check artifacts[0].kind == dakExecutable

suite "ccache interface":
  test "realizes upstream's Linux x86_64 build of the same release":
    let pkg = interfaceNamed("ccache")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url ==
      "https://github.com/ccache/ccache/releases/download/v4.14.4/" &
        "ccache-4.14.4-linux-x86_64-musl-static.tar.xz"
    check CcacheVersion in slice.url
    check slice.archiveType == "tar.xz"
    check slice.stripComponents == 1
    check slice.executablePath == "ccache"
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "ccache@" & CcacheVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:ccache@" & CcacheVersion &
      ":linux-x86_64:sha256:" & slice.sha256
