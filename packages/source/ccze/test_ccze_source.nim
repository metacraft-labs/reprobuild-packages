## Contract tests for the ccze source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureScript(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "cczeSource source recipe":
  test "pins the release tarball Debian keeps":
    let spec = registeredFetchSpec("cczeSource")
    check spec.url == CczeSourceUrl
    check spec.url ==
      "https://deb.debian.org/debian/pool/main/c/ccze/ccze_0.2.1.orig.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CczeSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("cczeSource")
    check versions.len == 1
    check versions[0].version == CczeVersion
    check versions[0].sourceRevision == "ccze-0.2.1"
    check versions[0].sourceUrl == CczeSourceUrl
    check versions[0].sourceRepository == CczeSourceRepository

  test "declares the build tools and the catalog libraries":
    check registeredAuthoredNativeBuildDeps("cczeSource") ==
      @CczeNativeBuildDeps
    check registeredBuildDeps("cczeSource") == @CczeBuildDeps
    check registeredRuntimeDeps("cczeSource") == @CczeBuildDeps

  test "applies the toolchain fixes before configuring":
    resetBuildActionRegistry()
    buildCczeSourcePackage()
    let script = configureScript()
    var last = -1
    for patch in CczeSourcePatches:
      let at = script.find(patch)
      check at > last
      last = at
    check last < script.find("/configure ")

  test "configures with the shipped script and the catalog libraries":
    resetBuildActionRegistry()
    buildCczeSourcePackage()
    let script = configureScript()
    for option in CczeFixedConfigureOptions:
      check option in script
    check ("PCRE_CONFIG=" & sourcePackageInstallRoot("pcre") &
      "/usr/bin/pcre-config") in script
    check "autoreconf" notin script

  test "publishes the colouriser and its CSS dumper":
    let artifacts = registeredArtifacts("cczeSource")
    check artifacts.mapIt(it.artifactName) == @["ccze", "ccze-cssdump"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
