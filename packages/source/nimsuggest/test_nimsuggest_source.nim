## The `nimsuggest` recipe: it builds upstream's Nim 2.4.2 nimsuggest with
## koch's flags against the release's own standard library, and installs it
## as a Nim prefix in which it finds that library at run time.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro

suite "nimsuggestSource":
  test "builds the Nim 2.4.2 release":
    let versions = registeredVersions("nimsuggestSource")
    check versions.len == 1
    check versions[0].version == "2.4.2"
    check versions[0].version == NimsuggestVersion
    check versions[0].sourceRevision == NimToolsNimTag
    check versions[0].sourceUrl == NimToolsNimSource.url
    check versions[0].sourceRepository == NimToolsNimRepository

  test "declares the build host's Nim, the fetch's tools and one executable":
    check registeredAuthoredNativeBuildDeps("nimsuggestSource") ==
      @NimsuggestNativeBuildDeps
    check registeredRuntimeDeps("nimsuggestSource").len == 0
    let artifacts = registeredArtifacts("nimsuggestSource")
    check artifacts.mapIt(it.artifactName) == @["nimsuggest"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the release's library":
    let script = nimsuggestBuildScript("/b", "/s")
    for flag in ["-d:danger", "--path:/b/src/nim", "--lib:/b/src/nim/lib",
                 "--skipParentCfg", "--typeHashPathMap:/b/src/=/src/",
                 "-o:bin/nimsuggest", "nimsuggest/nimsuggest.nim"]:
      check ("'" & flag & "'") in script
    check "(cd '/b/src/nim' && 'nim' 'c'" in script
    check "cp -a '/s/nim'/. '/b/src/nim'/" in script

  test "stages a Nim prefix with a relative command link":
    let script = nimsuggestBuildScript("/b", "/s")
    check "cp '/b/src/nim/bin/nimsuggest' '/b/destdir/usr/nim/bin/nimsuggest'" in
      script
    check "'/b/src/nim/lib' '/b/src/nim/config' '/b/destdir/usr/nim'/" in
      script
    check "ln -s ../nim/bin/nimsuggest '/b/destdir/usr/bin/nimsuggest'" in
      script
