## The `nimgrep` recipe: it builds upstream's Nim 2.4.2 nimgrep with koch's
## flags against the release's own standard library, and declares the PCRE1
## library that library's `std/re` loads at run time.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro

suite "nimgrepSource":
  test "builds the Nim 2.4.2 release":
    let versions = registeredVersions("nimgrepSource")
    check versions.len == 1
    check versions[0].version == "2.4.2"
    check versions[0].version == NimgrepVersion
    check versions[0].sourceRevision == NimToolsNimTag
    check versions[0].sourceUrl == NimToolsNimSource.url

  test "declares the build host's Nim and the PCRE1 it loads":
    check registeredAuthoredNativeBuildDeps("nimgrepSource") ==
      @NimgrepNativeBuildDeps
    check registeredRuntimeDeps("nimgrepSource") == @NimgrepRuntimeDeps
    # PCRE1 by the standard library's identity for it, which resolves from
    # a host or nixpkgs; the catalog's `pcre` recipe has no interface.
    check registeredRuntimeDeps("nimgrepSource") == @["pcre-config"]
    let artifacts = registeredArtifacts("nimgrepSource")
    check artifacts.mapIt(it.artifactName) == @["nimgrep"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the release's library":
    let script = nimgrepBuildScript("/b", "/s")
    for flag in ["-d:release", "--lib:/b/src/nim/lib", "--skipParentCfg",
                 "--typeHashPathMap:/b/src/=/src/", "-o:bin/nimgrep",
                 "tools/nimgrep.nim"]:
      check ("'" & flag & "'") in script
    check script.endsWith(
      "cp '/b/src/nim/bin/nimgrep' '/b/destdir/usr/bin/nimgrep'")
