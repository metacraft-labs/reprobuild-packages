## Interface and graph-shape tests for the libnftnl source recipe.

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

suite "libnftnlSource source recipe":
  test "pins the netfilter.org release tarball":
    let spec = registeredFetchSpec("libnftnlSource")
    check spec.url == LibnftnlSourceUrl
    check spec.url.startsWith("https://www.netfilter.org/projects/libnftnl/files/")
    check spec.url.endsWith("/libnftnl-" & LibnftnlVersion & ".tar.xz")
    check spec.hashHex == LibnftnlSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libnftnlSource")
    check versions.len == 1
    check versions[0].version == LibnftnlVersion
    check versions[0].sourceRevision == "libnftnl-" & LibnftnlVersion
    check versions[0].sourceUrl == LibnftnlSourceUrl
    check versions[0].sourceRepository == LibnftnlSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libnftnlSource") ==
      @LibnftnlNativeBuildDeps
    check registeredBuildDeps("libnftnlSource") == @LibnftnlBuildDeps
    check registeredRuntimeDeps("libnftnlSource") == @LibnftnlRuntimeDeps

  test "configures a shared-only build":
    resetBuildActionRegistry()
    buildLibnftnlSourcePackage()
    check configureScript().endsWith("../src/configure --prefix=/usr " &
      LibnftnlConfigureOptions.join(" ") & " && : > .repro-configure.stamp")
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libnftnlSource")
    check artifacts.mapIt(it.artifactName) == @["libNftnl"]
    check artifacts[0].packageName == "libnftnlSource"
    check artifacts[0].kind == dakLibrary

  test "builds on the libmnl release its configure script requires":
    check "libmnl >=1.0.4" in registeredBuildDeps("libnftnlSource")
    check "pkg-config" in registeredAuthoredNativeBuildDeps("libnftnlSource")
