## Interface and graph-shape tests for the fping source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  ## Builds the package again for the configurables as currently set and
  ## returns its configure command. The target exports are reset too, or
  ## the second build's targets collide with the first one's.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildFpingSourcePackage()
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "fpingSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("fpingSource")
    check spec.url == FpingSourceUrl
    check spec.url == "https://fping.org/dist/fping-5.6.tar.gz"
    check spec.hashHex == FpingSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("fpingSource")
    check versions.len == 1
    check versions[0].version == FpingVersion
    check versions[0].sourceRevision == "v" & FpingVersion
    check versions[0].sourceUrl == FpingSourceUrl
    check versions[0].sourceRepository == FpingSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fpingSource") ==
      @FpingNativeBuildDeps
    check registeredBuildDeps("fpingSource") == newSeq[string]()
    check registeredRuntimeDeps("fpingSource") == newSeq[string]()

  test "the configurables are registered with nixpkgs' defaults":
    for key in [FpingIpv4ConfigKey, FpingIpv6ConfigKey,
                FpingSafeLimitsConfigKey]:
      check key in registeredConfigKeys()
    check readConfigurable[bool](FpingIpv4ConfigKey)
    check readConfigurable[bool](FpingIpv6ConfigKey)
    check not readConfigurable[bool](FpingSafeLimitsConfigKey)

  test "the default build enables both address families explicitly":
    let command = configureCommand()
    check ("../src/configure --prefix=/usr " &
      "--disable-dependency-tracking --enable-ipv4 --enable-ipv6 ") in command
    check "--enable-safe-limits" notin command
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "the configurables reach configure":
    setConfigurable[bool](FpingIpv6ConfigKey, false)
    setConfigurable[bool](FpingSafeLimitsConfigKey, true)
    try:
      let command = configureCommand()
      check "--disable-ipv6" in command
      check "--enable-ipv6" notin command
      check "--enable-ipv4" in command
      check "--enable-safe-limits" in command
    finally:
      resetConfigurable(FpingIpv6ConfigKey)
      resetConfigurable(FpingSafeLimitsConfigKey)
    check "--enable-ipv6" in configureCommand()

  test "refuses to disable both address families, as upstream does":
    expect ValueError:
      discard fpingConfigureOptions(false, false, false)
    check fpingConfigureOptions(false, true, false) == @[
      "--disable-dependency-tracking", "--disable-ipv4", "--enable-ipv6"]

  test "publishes fping":
    let artifacts = registeredArtifacts("fpingSource")
    check artifacts.mapIt(it.artifactName) == @["fping"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "fpingSource"
