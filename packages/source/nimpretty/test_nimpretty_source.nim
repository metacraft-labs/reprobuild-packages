## The `nimpretty` recipe: it builds upstream's Nim 2.4.2 nimpretty with
## koch's flags against the release's own standard library and installs the
## one binary.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro

suite "nimprettySource":
  test "builds the Nim 2.4.2 release":
    let versions = registeredVersions("nimprettySource")
    check versions.len == 1
    check versions[0].version == "2.4.2"
    check versions[0].version == NimprettyVersion
    check versions[0].sourceRevision == NimToolsNimTag
    check versions[0].sourceUrl == NimToolsNimSource.url

  test "declares the build host's Nim, the fetch's tools and one executable":
    check registeredAuthoredNativeBuildDeps("nimprettySource") ==
      @NimprettyNativeBuildDeps
    check registeredRuntimeDeps("nimprettySource").len == 0
    let artifacts = registeredArtifacts("nimprettySource")
    check artifacts.mapIt(it.artifactName) == @["nimpretty"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the release's library":
    let script = nimprettyBuildScript("/b", "/s")
    for flag in ["-d:release", "--lib:/b/src/nim/lib", "--skipParentCfg",
                 "--typeHashPathMap:/b/src/=/src/", "-o:bin/nimpretty",
                 "nimpretty/nimpretty.nim"]:
      check ("'" & flag & "'") in script
    check "-d:danger" notin script

  test "installs the binary alone":
    let script = nimprettyBuildScript("/b", "/s")
    check script.endsWith(
      "cp '/b/src/nim/bin/nimpretty' '/b/destdir/usr/bin/nimpretty'")
    check "/b/destdir/usr/nim" notin script
