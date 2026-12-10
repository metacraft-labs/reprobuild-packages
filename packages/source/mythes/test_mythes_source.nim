## Contract tests for the mythes source recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc configureText(): string =
  resetBuildActionRegistry()
  buildMythesSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        result.add(arg.encodedValue)
        result.add('\n')
  doAssert result.len > 0, "mythes configure action is missing"

suite "mythesSource source recipe":
  test "pins the release LibreOffice's download.lst names":
    let spec = registeredFetchSpec("mythesSource")
    check spec.url == MythesSourceUrl
    check spec.url == "https://dev-www.libreoffice.org/src/mythes-1.2.7.tar.xz"
    check spec.hashHex == MythesSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mythesSource")
    check versions.len == 1
    check versions[0].version == MythesVersion
    check versions[0].sourceRevision == "v1.2.7"
    check versions[0].sourceRepository == MythesSourceRepository

  test "builds the library without hunspell or pkg-config":
    check registeredAuthoredNativeBuildDeps("mythesSource") ==
      @MythesNativeBuildDeps
    check registeredBuildDeps("mythesSource").len == 0
    check registeredRuntimeDeps("mythesSource").len == 0
    for dep in registeredAuthoredNativeBuildDeps("mythesSource"):
      check not dep.startsWith("hunspell")
      check not dep.startsWith("pkg-config")

  test "configure satisfies the hunspell probe and drops -Werror":
    let text = configureText()
    for flag in MythesConfigureOptions:
      check flag in text
    check "HUNSPELL_CFLAGS=" in text
    check "HUNSPELL_LIBS=" in text
    check "--disable-werror" in text

  test "publishes the versioned library":
    let artifacts = registeredArtifacts("mythesSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "libMythes"
    check artifacts[0].kind == dakLibrary
