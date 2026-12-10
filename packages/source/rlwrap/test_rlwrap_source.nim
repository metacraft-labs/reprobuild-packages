## Contract tests for the rlwrap source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "rlwrapSource source recipe":
  test "pins the upstream 0.48 release asset":
    let spec = registeredFetchSpec("rlwrapSource")
    check spec.kind == dfkTarball
    check spec.url == RlwrapSourceUrl
    check spec.url.contains("/releases/download/v0.48/rlwrap-0.48.tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == RlwrapSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("rlwrapSource")
    check versions.len == 1
    check versions[0].version == RlwrapVersion
    check versions[0].sourceRevision == "v0.48"

  test "links readline and the terminfo library":
    check registeredAuthoredNativeBuildDeps("rlwrapSource") ==
      @RlwrapNativeBuildDeps
    check registeredBuildDeps("rlwrapSource") == @RlwrapBuildDeps
    check registeredRuntimeDeps("rlwrapSource") == @RlwrapBuildDeps

  test "uses the bundled pty code instead of libptytty":
    # libptytty is not in this catalog; without the flag configure stops.
    check "--without-libptytty" in RlwrapConfigureOptions
    let deps = registeredBuildDeps("rlwrapSource") &
      registeredNativeBuildDeps("rlwrapSource")
    check not deps.anyIt(it.startsWith("libptytty"))
    # The release asset carries a generated configure.
    for absent in ["autoconf", "automake", "libtool"]:
      check not deps.anyIt(it.startsWith(absent))

  test "passes the configure options":
    resetBuildActionRegistry()
    buildRlwrapSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      let argv = action.call.arguments.mapIt(it.encodedValue).join(" ")
      if argv.contains("/configure --prefix=/usr"):
        inc configures
        for option in RlwrapConfigureOptions:
          check argv.contains(option)
    check configures == 1

  test "publishes the rlwrap command":
    let artifacts = registeredArtifacts("rlwrapSource")
    check artifacts.mapIt(it.artifactName) == @["rlwrap"]
    check artifacts[0].kind == dakExecutable
