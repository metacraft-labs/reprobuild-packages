## Contract tests for the libsodium source recipe.
##
## libsodium is built with upstream's defaults; what has to hold is the
## tarball pin, the full API (bupstash calls functions `--enable-minimal`
## leaves out), the shared-only build and the published library.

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

suite "libsodiumSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("libsodiumSource")
    check spec.packageName == "libsodiumSource"
    check spec.url == LibsodiumSourceUrl
    check spec.url == "https://download.libsodium.org/libsodium/releases/" &
      "libsodium-1.0.22.tar.gz"
    check spec.hashHex == LibsodiumSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `libsodium-1.0.22/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("libsodiumSource")
    check versions.len == 1
    check versions[0].version == LibsodiumVersion
    check versions[0].sourceRevision == "1.0.22-RELEASE"
    check versions[0].sourceUrl == LibsodiumSourceUrl
    check versions[0].sourceRepository == LibsodiumSourceRepository

  test "needs only a C toolchain":
    check registeredAuthoredNativeBuildDeps("libsodiumSource") ==
      @LibsodiumNativeBuildDeps
    check registeredBuildDeps("libsodiumSource").len == 0
    check registeredRuntimeDeps("libsodiumSource").len == 0

  test "configures the full shared library":
    resetBuildActionRegistry()
    buildLibsodiumSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.commandStatsId != "autotools_package.configure":
        continue
      inc configures
      let argv = action.argByName("argv").encodedValues().join(" ")
      check "./src/configure" in argv
      check "--prefix=/usr" in argv
      check "--disable-static" in argv
      check "--enable-minimal" notin argv
      # `--enable-opt` would tune the build for the build machine's CPU.
      check "--enable-opt" notin argv
    check configures == 1

  test "publishes libsodium":
    let artifacts = registeredArtifacts("libsodiumSource")
    check artifacts.mapIt(it.artifactName) == @["libSodium"]
    check artifacts[0].packageName == "libsodiumSource"
    check artifacts[0].kind == dakLibrary
