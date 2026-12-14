## The `nimgrep` recipe: it builds the Nim fork's nimgrep with koch's
## flags against the fork tree's own standard library, and declares the PCRE1
## library that library's `std/re` loads at run time.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro
import "../../interfaces/nimgrep/repro" as nimgrepInterface

suite "nimgrepSource":
  test "builds the nim-fork recipe's tree":
    let versions = registeredVersions("nimgrepSource")
    check versions.len == 1
    check versions[0].version == "2.3.1"
    check versions[0].version == NimgrepVersion
    check versions[0].sourceRevision == NimToolsNimRevision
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

  test "compiles with koch's flags against the tree's library":
    let script = nimgrepBuildScript("/b", "/s")
    for flag in ["-d:release", "--lib:/b/src/nim/lib", "--skipParentCfg",
                 "--typeHashPathMap:/b/src/=/src/", "-o:bin/nimgrep",
                 "tools/nimgrep.nim"]:
      check ("'" & flag & "'") in script
    check script.endsWith(
      "cp '/b/src/nim/bin/nimgrep' '/b/destdir/usr/bin/nimgrep'")

suite "nimgrep interface":
  test "declares no realization that would put another Nim on PATH":
    # Upstream's Nim release archive is a whole prefix of another release:
    # an archive arm would put its `nim`, `nimble`, `atlas` and the rest of
    # its `bin/` on PATH beside `nimgrep`.
    let iface = registeredPackages().filterIt(it.packageName == "nimgrep")
    check iface.len == 1
    check iface[0].tarballProvisioning.len == 0
    check iface[0].nixProvisioning.len == 0
    check iface[0].scoopProvisioning.len == 0
    check iface[0].environmentPrefixProvisioning.len == 0
