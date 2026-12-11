## Interface and graph-shape tests for the libmnl source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  ## The `sh -c` body of the configure action.
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          return arg.encodedValue.split('\x1f')[2]
  raise newException(ValueError, "configure action not found")

suite "libmnlSource source recipe":
  test "pins the netfilter.org release tarball":
    let spec = registeredFetchSpec("libmnlSource")
    check spec.url == LibmnlSourceUrl
    check spec.url.startsWith("https://www.netfilter.org/projects/libmnl/files/")
    check spec.url.endsWith("/libmnl-" & LibmnlVersion & ".tar.bz2")
    check spec.hashHex == LibmnlSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libmnlSource")
    check versions.len == 1
    check versions[0].version == LibmnlVersion
    check versions[0].sourceRevision == "libmnl-" & LibmnlVersion
    check versions[0].sourceUrl == LibmnlSourceUrl
    check versions[0].sourceRepository == LibmnlSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libmnlSource") ==
      @LibmnlNativeBuildDeps
    check registeredBuildDeps("libmnlSource") == @LibmnlBuildDeps
    check registeredRuntimeDeps("libmnlSource").len == 0

  test "configures a shared-only build without documentation":
    resetBuildActionRegistry()
    buildLibmnlSourcePackage()
    check configureScript().endsWith("../src/configure --prefix=/usr " &
      LibmnlConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libmnlSource")
    check artifacts.mapIt(it.artifactName) == @["libMnl"]
    check artifacts[0].packageName == "libmnlSource"
    check artifacts[0].kind == dakLibrary
