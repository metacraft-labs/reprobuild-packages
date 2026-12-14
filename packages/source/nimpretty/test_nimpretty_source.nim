## The `nimpretty` recipe: it builds the Nim fork's nimpretty with
## koch's flags against the fork tree's own standard library and installs the
## one binary.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ../nim_tool_test_support
import ./repro
import "../../interfaces/nimpretty/repro" as nimprettyInterface

suite "nimprettySource":
  test "builds the nim-fork recipe's tree":
    let versions = registeredVersions("nimprettySource")
    check versions.len == 1
    check versions[0].version == "2.3.1"
    check versions[0].version == NimprettyVersion
    check versions[0].sourceRevision == NimToolsNimRevision
    check versions[0].sourceUrl == NimToolsNimSource.url

  test "declares the build host's Nim, the fetch's tools and one executable":
    check registeredAuthoredNativeBuildDeps("nimprettySource") ==
      @NimprettyNativeBuildDeps
    check registeredRuntimeDeps("nimprettySource").len == 0
    let artifacts = registeredArtifacts("nimprettySource")
    check artifacts.mapIt(it.artifactName) == @["nimpretty"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the tree's library":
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

suite "nimpretty interface":
  test "declares no realization that would put another Nim on PATH":
    # Upstream's Nim release archive is a whole prefix of another release:
    # an archive arm would put its `nim`, `nimble`, `atlas` and the rest of
    # its `bin/` on PATH beside `nimpretty`.
    let iface = registeredPackages().filterIt(it.packageName == "nimpretty")
    check iface.len == 1
    check iface[0].tarballProvisioning.len == 0
    check iface[0].nixProvisioning.len == 0
    check iface[0].scoopProvisioning.len == 0
    check iface[0].environmentPrefixProvisioning.len == 0

suite "nimprettySource build block":
  test "registers the compile edge with the output its script writes":
    resetBuildActionRegistry()
    buildNimprettySourcePackage()
    let compile = compileAction("nimpretty")
    check compile.outputs.len == 1
    check compile.outputs[0].endsWith("/destdir/usr/bin/nimpretty")
    # The declared output is the path the build program writes.
    check shellQuote(compile.outputs[0]) in compile.argv[^1]
    check compile.toolIdentityRefs == @NimToolBuildTools
    check compile.deps.len == 6
    check compile.inputs.len == 6

  test "declares exactly the tools its edges run":
    resetBuildActionRegistry()
    buildNimprettySourcePackage()
    let declared = toolNames(
      registeredAuthoredNativeBuildDeps("nimprettySource"))
    let used = usedTools()
    for tool in declared:
      checkpoint("declared but run by no edge: " & tool)
      check tool in used
    for tool in used:
      checkpoint("run but not declared: " & tool)
      check tool in declared
