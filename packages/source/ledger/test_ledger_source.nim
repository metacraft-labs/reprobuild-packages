## Contract tests for the Ledger source recipe: the pinned tag archive, the
## dependency interface and the CMake graph.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionText(action: BuildActionDef): string =
  for arg in action.call.arguments:
    result.add(arg.encodedValue.replace('\x1f', ' '))
    result.add(' ')

suite "ledgerSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("ledgerSource")
    check spec.url == LedgerSourceUrl
    check spec.url.startsWith(LedgerSourceRepository &
      "/archive/refs/tags/v" & LedgerVersion)
    check spec.hashHex == LedgerSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ledgerSource")
    check versions.len == 1
    check versions[0].version == LedgerVersion
    check versions[0].sourceRevision == "v" & LedgerVersion
    check versions[0].sourceUrl == LedgerSourceUrl
    check versions[0].sourceRepository == LedgerSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ledgerSource") ==
      @LedgerNativeBuildDeps
    check registeredBuildDeps("ledgerSource") == @LedgerBuildDeps
    check registeredRuntimeDeps("ledgerSource") == @LedgerBuildDeps

  test "builds without Python, GPGME, ICU or the Texinfo manual":
    for option in ["USE_PYTHON=OFF", "USE_GPGME=OFF", "BUILD_DOCS=OFF",
                   "CMAKE_DISABLE_FIND_PACKAGE_ICU=ON"]:
      check option in LedgerCmakeOptions

  test "configures upstream's CMake project with the declared options":
    resetBuildActionRegistry()
    buildLedgerSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.call.packageName != "cmake":
        continue
      let text = action.actionText()
      if "Ninja" in text:
        inc configures
        for option in LedgerCmakeOptions:
          check option in text
    check configures == 1

  test "publishes the executable and the library":
    let artifacts = registeredArtifacts("ledgerSource")
    check artifacts.mapIt(it.artifactName) == @["ledger", "libLedger"]
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
