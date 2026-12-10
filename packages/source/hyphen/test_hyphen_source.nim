## Contract tests for the hyphen source recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc allArguments(): string =
  resetBuildActionRegistry()
  buildHyphenSourcePackage()
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      result.add(arg.encodedValue)
      result.add('\n')

suite "hyphenSource source recipe":
  test "pins the release LibreOffice's download.lst names":
    let spec = registeredFetchSpec("hyphenSource")
    check spec.url == HyphenSourceUrl
    check spec.url == "https://dev-www.libreoffice.org/src/hyphen-2.8.10.tar.gz"
    check spec.hashHex == HyphenSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("hyphenSource")
    check versions.len == 1
    check versions[0].version == HyphenVersion
    check versions[0].sourceRevision == "v2.8.10"
    check versions[0].sourceRepository == HyphenSourceRepository

  test "needs only a C toolchain":
    check registeredAuthoredNativeBuildDeps("hyphenSource") ==
      @HyphenNativeBuildDeps
    check registeredBuildDeps("hyphenSource").len == 0
    check registeredRuntimeDeps("hyphenSource").len == 0

  test "leaves the en_US patterns to hunspell-dictionaries by default":
    let text = allArguments()
    check "--disable-static" in text
    check HyphenDropEnUsPatterns in text
    check hyphenPostInstall(enUsPatterns = true).len == 0
    check hyphenPostInstall(enUsPatterns = false) == @[HyphenDropEnUsPatterns]

  test "publishes the library":
    let artifacts = registeredArtifacts("hyphenSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "libHyphen"
    check artifacts[0].kind == dakLibrary
