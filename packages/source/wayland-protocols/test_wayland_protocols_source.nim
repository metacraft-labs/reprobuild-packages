## Interface and graph-shape tests for the wayland-protocols source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "waylandProtocolsSource source recipe":
  test "pins the release tarball by its published digest":
    let spec = registeredFetchSpec("waylandProtocolsSource")
    check spec.url == WaylandProtocolsSourceUrl
    check spec.url.startsWith(WaylandProtocolsSourceRepository & "/-/releases/")
    check spec.hashHex == WaylandProtocolsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("waylandProtocolsSource")
    check versions.len == 1
    check versions[0].version == WaylandProtocolsVersion
    check versions[0].sourceRevision == WaylandProtocolsVersion
    check versions[0].sourceUrl == WaylandProtocolsSourceUrl
    check versions[0].sourceRepository == WaylandProtocolsSourceRepository

  test "declares Meson and wayland-scanner, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("waylandProtocolsSource") ==
      @WaylandProtocolsNativeBuildDeps
    check registeredBuildDeps("waylandProtocolsSource").len == 0
    check registeredRuntimeDeps("waylandProtocolsSource").len == 0

  test "configures Meson without the test programs":
    resetBuildActionRegistry()
    buildWaylandProtocolsSourcePackage()
    var setups = 0
    for action in registeredBuildActions():
      let text = action.call.arguments.mapIt(it.encodedValue).join(" ")
      if action.call.packageName == "meson" and "tests=" in text:
        inc setups
        check "tests=false" in text
        check "nofallback" in text
      check action.call.packageName notin ["cmake", "make"]
    check setups == 1

  test "publishes the protocol data as a files collection":
    let artifacts = registeredArtifacts("waylandProtocolsSource")
    check artifacts.mapIt(it.artifactName) == @["waylandProtocolsData"]
    check artifacts[0].packageName == "waylandProtocolsSource"
