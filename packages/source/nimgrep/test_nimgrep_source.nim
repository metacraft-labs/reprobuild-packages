## The `nimgrep` recipe: it builds the Nim fork's nimgrep with koch's
## flags against the fork tree's own standard library, and links the
## catalog's PCRE1 instead of loading whatever PCRE1 the host has.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ../nim_tool_test_support
import ../source_recipe_paths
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

  test "links the catalog's PCRE1 and declares no runtime dependency":
    check registeredAuthoredNativeBuildDeps("nimgrepSource") ==
      @NimgrepNativeBuildDeps
    # The `pcre` sibling recipe, whose `lib/` the link records as the
    # binary's run path (`-Wl,-rpath`). No host PCRE1 is named, by identity
    # or by path.
    check registeredBuildDeps("nimgrepSource") == @NimgrepBuildDeps
    check registeredBuildDeps("nimgrepSource") == @["pcre"]
    check registeredRuntimeDeps("nimgrepSource").len == 0
    let artifacts = registeredArtifacts("nimgrepSource")
    check artifacts.mapIt(it.artifactName) == @["nimgrep"]
    check artifacts[0].kind == dakExecutable

  test "links PCRE1 at build time instead of loading it by name":
    let script = nimgrepBuildScript("/b", "/s", "/p/usr")
    for flag in ["-d:usePcreHeader", "--passC:-I/p/usr/include",
                 "--passL:-L/p/usr/lib", "--passL:-lpcre",
                 "--passL:-Wl,-rpath,/p/usr/lib",
                 "--passC:-Wno-error=incompatible-pointer-types"]:
      check ("'" & flag & "'") in script
    # The build block passes the `pcre` sibling's install tree, and its
    # compile edge records that tree's `lib/` as the run path.
    resetBuildActionRegistry()
    buildNimgrepSourcePackage()
    let compiled = compileAction("nimgrep").argv
    check compiled.len == 3
    let lib = sourcePackageInstallPath("pcre", "usr", "lib")
    check ("'--passC:-I" & sourcePackageInstallPath("pcre", "usr", "include") &
      "'") in compiled[^1]
    check ("'--passL:-L" & lib & "'") in compiled[^1]
    check ("'--passL:-Wl,-rpath," & lib & "'") in compiled[^1]

  test "stops before compiling when the pcre sibling is not built":
    # Without the check, gcc would take a host libpcre from its default
    # search paths when the sibling's directories do not exist.
    let script = nimgrepBuildScript("/b", "/s", "/p/usr")
    let guard = "test -f '/p/usr/include/pcre.h' && " &
      "test -e '/p/usr/lib/libpcre.so' || {"
    check guard in script
    check script.find(guard) < script.find("'nim' 'c'")
    resetBuildActionRegistry()
    buildNimgrepSourcePackage()
    check ("test -f " &
      shellQuote(sourcePackageInstallPath("pcre", "usr", "include",
        "pcre.h")) & " && ") in compileAction("nimgrep").argv[^1]

  test "compiles with koch's flags against the tree's library":
    let script = nimgrepBuildScript("/b", "/s", "/p/usr")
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

suite "nimgrepSource build block":
  test "registers the compile edge with the output its script writes":
    resetBuildActionRegistry()
    buildNimgrepSourcePackage()
    let compile = compileAction("nimgrep")
    check compile.outputs.len == 1
    check compile.outputs[0].endsWith("/destdir/usr/bin/nimgrep")
    # The declared output is the path the build program writes.
    check shellQuote(compile.outputs[0]) in compile.argv[^1]
    check compile.toolIdentityRefs == @NimToolBuildTools
    check compile.deps.len == 6
    check compile.inputs.len == 6

  test "declares exactly the tools its edges run":
    resetBuildActionRegistry()
    buildNimgrepSourcePackage()
    let declared = toolNames(
      registeredAuthoredNativeBuildDeps("nimgrepSource"))
    let used = usedTools()
    for tool in declared:
      checkpoint("declared but run by no edge: " & tool)
      check tool in used
    for tool in used:
      checkpoint("run but not declared: " & tool)
      check tool in declared
