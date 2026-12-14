## The `nimsuggest` recipe: it builds the Nim fork's nimsuggest with
## koch's flags against the fork tree's own standard library, and installs it
## as a Nim prefix in which it finds that library at run time.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro
import "../../interfaces/nimsuggest/repro" as nimsuggestInterface

suite "nimsuggestSource":
  test "builds the nim-fork recipe's tree":
    let versions = registeredVersions("nimsuggestSource")
    check versions.len == 1
    check versions[0].version == "2.3.1"
    check versions[0].version == NimsuggestVersion
    check versions[0].sourceRevision == NimToolsNimRevision
    check versions[0].sourceUrl == NimToolsNimSource.url
    check versions[0].sourceRepository == NimToolsNimRepository

  test "declares the build host's Nim, the fetch's tools and one executable":
    check registeredAuthoredNativeBuildDeps("nimsuggestSource") ==
      @NimsuggestNativeBuildDeps
    check registeredRuntimeDeps("nimsuggestSource").len == 0
    let artifacts = registeredArtifacts("nimsuggestSource")
    check artifacts.mapIt(it.artifactName) == @["nimsuggest"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the tree's library":
    let script = nimsuggestBuildScript("/b", "/s")
    for flag in ["-d:danger", "--path:/b/src/nim", "--lib:/b/src/nim/lib",
                 "--skipParentCfg", "--typeHashPathMap:/b/src/=/src/",
                 "-o:bin/nimsuggest", "nimsuggest/nimsuggest.nim"]:
      check ("'" & flag & "'") in script
    check "(cd '/b/src/nim' && 'nim' 'c'" in script
    check "cp -a '/s/nim'/. '/b/src/nim'/" in script
    check "cp -a '/s/nim-stew' '/b/src/nim/dist/nim-stew'" in script

  test "stages a Nim prefix with a relative command link":
    let script = nimsuggestBuildScript("/b", "/s")
    check "cp '/b/src/nim/bin/nimsuggest' '/b/destdir/usr/nim/bin/nimsuggest'" in
      script
    check ("'/b/src/nim/lib' '/b/src/nim/config' '/b/src/nim/dist' " &
      "'/b/destdir/usr/nim'/") in script
    check "ln -s ../nim/bin/nimsuggest '/b/destdir/usr/bin/nimsuggest'" in
      script

suite "nimsuggest interface":
  test "declares no realization that would put another Nim on PATH":
    # Upstream's Nim release archive is a whole prefix of another release:
    # an archive arm would put its `nim`, `nimble`, `atlas` and the rest of
    # its `bin/` on PATH beside `nimsuggest`.
    let iface = registeredPackages().filterIt(it.packageName == "nimsuggest")
    check iface.len == 1
    check iface[0].tarballProvisioning.len == 0
    check iface[0].nixProvisioning.len == 0
    check iface[0].scoopProvisioning.len == 0
    check iface[0].environmentPrefixProvisioning.len == 0
