## Contract tests for the ugrep source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../source_recipe_paths
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc shellScripts(): seq[string] =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"]:
      result.add(argv[2])

proc configureScript(): string =
  for script in shellScripts():
    if "/configure " in script:
      return script
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "ugrepSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("ugrepSource")
    check spec.url == UgrepSourceUrl
    check spec.url ==
      "https://github.com/Genivia/ugrep/archive/refs/tags/v7.8.5.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == UgrepSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("ugrepSource")
    check versions.len == 1
    check versions[0].version == UgrepVersion
    check versions[0].sourceRevision == "v7.8.5"
    check versions[0].sourceUrl == UgrepSourceUrl
    check versions[0].sourceRepository == UgrepSourceRepository

  test "declares the build tools and the catalog libraries":
    check registeredAuthoredNativeBuildDeps("ugrepSource") ==
      @UgrepNativeBuildDeps
    check registeredBuildDeps("ugrepSource") == @UgrepBuildDeps
    check registeredRuntimeDeps("ugrepSource") == @UgrepBuildDeps

  test "points every library check at the catalog build":
    resetBuildActionRegistry()
    buildUgrepSourcePackage()
    let script = configureScript()
    for (option, dep) in [("--with-pcre2=", "pcre2"), ("--with-zlib=", "zlib"),
                          ("--with-bzlib=", "bzip2"), ("--with-lzma=", "xz"),
                          ("--with-zstd=", "zstd")]:
      check (option & sourcePackageInstallRoot(dep) & "/usr") in script
    for option in UgrepFixedConfigureOptions:
      check option in script

  test "builds in the source tree":
    resetBuildActionRegistry()
    buildUgrepSourcePackage()
    let script = configureScript()
    # An out-of-tree build would first remove the separate build directory.
    check "rm -rf" notin script
    check "cd src && " in script
    check "../src/configure --prefix=/usr " in script

  test "fixes the SIMD flags for both make invocations":
    resetBuildActionRegistry()
    buildUgrepSourcePackage()
    let actions = makeActions()
    check actions.len == 2
    for action in actions:
      let vars = action.argValues("vars")
      for value in UgrepSimdMakeVars:
        check value in vars
      check not vars.anyIt(it.startsWith("CXXFLAGS="))

  test "adds no grep links by default":
    check not ugrepGrepLinksRequested()
    resetBuildActionRegistry()
    buildUgrepSourcePackage()
    for script in shellScripts():
      check "/usr/bin/grep" notin script

  test "the createGrepReplacementLinks configurable adds the links":
    setConfigurable[bool](UgrepGrepLinksConfigKey, true)
    try:
      check ugrepGrepLinksRequested()
      resetBuildActionRegistry()
      buildUgrepSourcePackage()
      let scripts = shellScripts()
      for name in UgrepGrepNames:
        let link = "ln -sf ugrep \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/" &
          name & "\""
        check scripts.anyIt(link in it)
    finally:
      resetConfigurable(UgrepGrepLinksConfigKey)
    check not ugrepGrepLinksRequested()

  test "publishes the search commands":
    let artifacts = registeredArtifacts("ugrepSource")
    check artifacts.mapIt(it.artifactName) == @["ugrep", "ug", "ugrep-indexer"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
