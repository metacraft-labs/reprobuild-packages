## The `nimgrep` recipe: it builds the Nim fork's nimgrep with koch's
## flags against the fork tree's own standard library, and links the
## catalog's PCRE1 instead of loading whatever PCRE1 the host has.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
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

  test "builds against the catalog's PCRE1 and needs nothing at run time":
    check registeredAuthoredNativeBuildDeps("nimgrepSource") ==
      @NimgrepNativeBuildDeps
    # The `pcre` sibling recipe: the install mirror adds its `lib/` to the
    # binary's run path. No host PCRE1 is named, by identity or by path.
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
                 "--passC:-Wno-error=incompatible-pointer-types"]:
      check ("'" & flag & "'") in script
    # The build block passes the `pcre` sibling's install tree.
    resetBuildActionRegistry()
    buildNimgrepSourcePackage()
    var compile: BuildActionDef
    for action in registeredBuildActions():
      if action.id == "nimgrep.compile":
        compile = action
    var argv: seq[string]
    for arg in compile.call.arguments:
      if arg.name == "argv":
        argv = arg.encodedValue.split('\x1f')
    check argv.len == 3
    check ("'--passC:-I" & sourcePackageInstallPath("pcre", "usr", "include") &
      "'") in argv[^1]
    check ("'--passL:-L" & sourcePackageInstallPath("pcre", "usr", "lib") &
      "'") in argv[^1]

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
