## Contract tests for the lnav source recipe.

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

suite "lnavSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lnavSource")
    check spec.url == LnavSourceUrl
    check spec.url == "https://github.com/tstack/lnav/releases/download/" &
      "v0.14.1/lnav-0.14.1.tar.bz2"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == LnavSourceHash
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release":
    let versions = registeredVersions("lnavSource")
    check versions.len == 1
    check versions[0].version == LnavVersion
    check versions[0].sourceRevision == "v0.14.1"
    check versions[0].sourceUrl == LnavSourceUrl
    check versions[0].sourceRepository == LnavSourceRepository

  test "declares the build tools and the catalog libraries":
    check registeredAuthoredNativeBuildDeps("lnavSource") ==
      @LnavNativeBuildDeps
    check registeredBuildDeps("lnavSource") == @LnavBuildDeps
    check registeredRuntimeDeps("lnavSource") == @LnavBuildDeps
    check "libunistring" in registeredBuildDeps("lnavSource")
    for absent in ["libarchive", "readline", "ncurses"]:
      check not registeredBuildDeps("lnavSource").anyIt(it.startsWith(absent))

  test "turns off libarchive and the Rust extension":
    resetBuildActionRegistry()
    buildLnavSourcePackage()
    let script = configureScript()
    for option in LnavFixedConfigureOptions:
      check option in script
    check script.endsWith(" && : > .repro-configure.stamp")

  test "points the library checks at the catalog builds":
    resetBuildActionRegistry()
    buildLnavSourcePackage()
    let script = configureScript()
    check ("--with-pcre2=" & sourcePackageInstallRoot("pcre2") & "/usr") in
      script
    check ("--with-sqlite3=" & sourcePackageInstallRoot("sqlite") & "/usr") in
      script
    check ("--with-libcurl=" & sourcePackageInstallRoot("curl") & "/usr") in
      script

  test "publishes the lnav executable":
    let artifacts = registeredArtifacts("lnavSource")
    check artifacts.mapIt(it.artifactName) == @["lnav"]
    check artifacts[0].kind == dakExecutable
