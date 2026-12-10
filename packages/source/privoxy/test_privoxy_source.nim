## Interface and graph-shape tests for the Privoxy source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/privoxy/repro as privoxyInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

const OptionKeys = [
  PrivoxyHttpsInspectionConfigKey,
  PrivoxyCompressionConfigKey,
  PrivoxyExternalFiltersConfigKey,
]

suite "privoxySource source recipe":
  test "pins the upstream 4.2.0 source release":
    let spec = registeredFetchSpec("privoxySource")
    check spec.url == PrivoxySourceUrl
    check spec.url.endsWith(
      "/Sources/4.2.0%20%28stable%29/privoxy-4.2.0-stable-src.tar.gz")
    check spec.hashHex == PrivoxySourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("privoxySource")
    check versions.len == 1
    check versions[0].version == PrivoxyVersion
    check versions[0].sourceRevision == "v_4_2_0"
    check versions[0].sourceUrl == PrivoxySourceUrl
    check versions[0].sourceRepository == PrivoxySourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("privoxySource") ==
      @PrivoxyNativeBuildDeps
    check registeredBuildDeps("privoxySource") == @PrivoxyLibraryDeps
    check registeredRuntimeDeps("privoxySource") == @PrivoxyLibraryDeps

  test "the options are registered with Nixpkgs' flags as defaults":
    let keys = registeredConfigKeys()
    for key in OptionKeys:
      check key in keys
      check readConfigurable[bool](key) == true
    check privoxyRequestedConfigureOptions() == privoxyConfigureOptions()

  test "each option renders its own configure switch":
    check privoxyConfigureOptions() == @PrivoxyBaseConfigureOptions & @[
      "--with-openssl", "--enable-compression", "--enable-external-filters"]
    check "--without-openssl" in
      privoxyConfigureOptions(httpsInspection = false)
    check "--disable-compression" in
      privoxyConfigureOptions(compression = false)
    check "--disable-external-filters" in
      privoxyConfigureOptions(externalFilters = false)
    check "--without-brotli" in privoxyConfigureOptions()

  test "regenerates configure, then configures in the source tree":
    resetBuildActionRegistry()
    buildPrivoxySourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; " & PrivoxyAutogenCommand & "; ")
    check "mkdir -p src && cd src && " in script
    check script.endsWith("../src/configure --prefix=/usr " &
      privoxyConfigureOptions().join(" "))
    check "rm -rf" notin script

  test "builds without stripping and drops the staged log tree":
    resetBuildActionRegistry()
    buildPrivoxySourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in PrivoxyMakeVars:
        check value in vars
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
    check builds == 1
    check installs == 1
    var cleanups = 0
    for action in registeredBuildActions():
      if action.id.startsWith("autotools-la-cleanup-privoxySource-"):
        inc cleanups
        check PrivoxyPostInstallCommand in action.argValues("argv")[2]
    check cleanups == 1

  test "publishes the daemon the interface declares":
    let artifacts = registeredArtifacts("privoxySource")
    check artifacts.mapIt(it.artifactName) == @["privoxy"]
    check artifacts[0].kind == dakExecutable

    let declared = registeredArtifacts("privoxy")
    check declared.mapIt(it.artifactName) == @["privoxy"]
    check declared[0].kind == dakExecutable
