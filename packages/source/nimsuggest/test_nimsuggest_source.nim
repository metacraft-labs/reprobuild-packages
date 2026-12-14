## The `nimsuggest` recipe: it builds the Nim fork's nimsuggest with
## koch's flags against the fork tree's own standard library, and installs it
## as a Nim prefix in which it finds that library at run time.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ../nim_tool_test_support
import ../source_recipe_paths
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
    check registeredBuildDeps("nimsuggestSource") == @["pcre", "zstd"]
    let artifacts = registeredArtifacts("nimsuggestSource")
    check artifacts.mapIt(it.artifactName) == @["nimsuggest"]
    check artifacts[0].kind == dakExecutable

  test "compiles with koch's flags against the tree's library":
    let script = nimsuggestBuildScript("/b", "/s", "/p/usr", "/z/usr")
    for flag in ["-d:danger", "--path:/b/src/nim", "--lib:/b/src/nim/lib",
                 "--skipParentCfg", "--typeHashPathMap:/b/src/=/src/",
                 "-o:bin/nimsuggest", "nimsuggest/nimsuggest.nim"]:
      check ("'" & flag & "'") in script
    check "(cd '/b/src/nim' && 'nim' 'c'" in script
    check "cp -a '/s/nim'/. '/b/src/nim'/" in script
    check "cp -a '/s/nim-stew' '/b/src/nim/dist/nim-stew'" in script

  test "stages a Nim prefix with a relative command link":
    let script = nimsuggestBuildScript("/b", "/s", "/p/usr", "/z/usr")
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

suite "nimsuggestSource build block":
  test "registers the compile edge with the output its script writes":
    resetBuildActionRegistry()
    buildNimsuggestSourcePackage()
    let compile = compileAction("nimsuggest")
    check compile.outputs.len == 1
    check compile.outputs[0].endsWith("/destdir/usr/nim/bin/nimsuggest")
    # The declared output is the path the build program writes.
    check shellQuote(compile.outputs[0]) in compile.argv[^1]
    check compile.toolIdentityRefs == @NimPrefixToolBuildTools
    check compile.deps.len == 6
    check compile.inputs.len == 6

  test "declares exactly the tools its edges run":
    resetBuildActionRegistry()
    buildNimsuggestSourcePackage()
    let declared = toolNames(
      registeredAuthoredNativeBuildDeps("nimsuggestSource"))
    let used = usedTools()
    for tool in declared:
      checkpoint("declared but run by no edge: " & tool)
      check tool in used
    for tool in used:
      checkpoint("run but not declared: " & tool)
      check tool in declared

suite "nimsuggestSource libraries":
  test "links the catalog's PCRE1 and zstd, with their lib/ as run path":
    # The fork's compiler modules link libzstd and use std/re; without this
    # the linker takes the build host's libzstd and the loader the run
    # host's libpcre.
    let script = nimsuggestBuildScript("/b", "/s", "/p/usr", "/z/usr")
    for flag in ["-d:usePcreHeader",
                 "--passC:-Wno-error=incompatible-pointer-types",
                 "--passC:-I/p/usr/include", "--passL:-L/p/usr/lib",
                 "--passL:-lpcre", "--passL:-Wl,-rpath,/p/usr/lib",
                 "--passC:-I/z/usr/include", "--passL:-L/z/usr/lib",
                 "--passL:-lzstd", "--passL:-Wl,-rpath,/z/usr/lib"]:
      check ("'" & flag & "'") in script
    resetBuildActionRegistry()
    buildNimsuggestSourcePackage()
    let compiled = compileAction("nimsuggest").argv[^1]
    for (dep, lib) in [("pcre", "pcre"), ("zstd", "zstd")]:
      check ("'--passL:-L" & sourcePackageInstallPath(dep, "usr", "lib") &
        "'") in compiled
      check ("'--passL:-Wl,-rpath," &
        sourcePackageInstallPath(dep, "usr", "lib") & "'") in compiled
      check ("'--passL:-l" & lib & "'") in compiled

  test "stops before compiling when a linked sibling is not built":
    # Without the checks, gcc would take a host libpcre or libzstd from its
    # default search paths when a sibling's directories do not exist.
    let script = nimsuggestBuildScript("/b", "/s", "/p/usr", "/z/usr")
    let compileAt = script.find("'nim' 'c'")
    for guard in ["test -f '/p/usr/include/pcre.h' && " &
                    "test -e '/p/usr/lib/libpcre.so' || {",
                  "test -f '/z/usr/include/zstd.h' && " &
                    "test -e '/z/usr/lib/libzstd.so' || {"]:
      check guard in script
      check script.find(guard) in 0 ..< compileAt
