## Contract tests for the calcurse source recipe: the pinned release, the
## dependency interface, the `nls` option and the autotools graph.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc actionText(action: BuildActionDef): string =
  for arg in action.call.arguments:
    result.add(arg.encodedValue.replace('\x1f', ' '))
    result.add(' ')

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let text = action.actionText()
    if "configure" in text and "--prefix=" in text:
      result.add(text)

suite "calcurseSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("calcurseSource")
    check spec.url == CalcurseSourceUrl
    check spec.url.startsWith("https://calcurse.org/files/")
    check spec.hashHex == CalcurseSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("calcurseSource")
    check versions.len == 1
    check versions[0].version == CalcurseVersion
    check versions[0].sourceRevision == "v" & CalcurseVersion
    check versions[0].sourceUrl == CalcurseSourceUrl
    check versions[0].sourceRepository == CalcurseSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("calcurseSource") ==
      @CalcurseNativeBuildDeps
    check registeredBuildDeps("calcurseSource") == @CalcurseBuildDeps
    check registeredRuntimeDeps("calcurseSource") == @CalcurseBuildDeps

  test "the nls configurable is registered and defaults to on":
    check CalcurseNlsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](CalcurseNlsConfigKey)
    check calcurseNlsRequested()

  test "nls selects the message catalogs and nothing else":
    let withNls = calcurseConfigureOptions(nls = true)
    let withoutNls = calcurseConfigureOptions(nls = false)
    check withNls == @CalcurseConfigureOptions
    check "--disable-nls" notin withNls
    check withoutNls == withNls & @["--disable-nls"]

  test "configures with the declared options":
    resetBuildActionRegistry()
    buildCalcurseSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    for script in scripts:
      for option in CalcurseConfigureOptions:
        check option in script
      check "--disable-nls" notin script

  test "publishes the calcurse executable":
    let artifacts = registeredArtifacts("calcurseSource")
    check artifacts.mapIt(it.artifactName) == @["calcurse"]
    check artifacts[0].kind == dakExecutable
