## The `nimlsp` recipe: nimlsp 0.4.8 and its three vendored dependencies,
## built against the Nim fork's nimsuggest, with the default Nim
## prefix made relative to the installed binary.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ../nim_tool_test_support
import ../source_recipe_paths
import ./repro

suite "nimlspSource":
  test "pins nimlsp 0.4.8 and its dependencies to 64-hex digests":
    check NimlspRevision.len == 40
    check NimlspRevision in NimlspSource.url
    let archives = nimlspArchives()
    check archives.mapIt(it.name) == @["nimlsp", "jsonschema",
      "ast_pattern_matching", "asynctools", "nim",
      "codetracer-trace-format-nim", "nim-stew", "nim-results", "checksums",
      "nimony"]
    for archive in archives:
      check archive.sha256.len == 64
      check archive.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check archive.stripComponents == 1
    for archive in archives:
      check archive.url.startsWith("https://github.com/")
    let versions = registeredVersions("nimlspSource")
    check versions.len == 1
    check versions[0].version == "0.4.8"
    check versions[0].version == NimlspVersion
    check versions[0].sourceRevision == NimlspRevision

  test "declares the build host's Nim, the fetches' and the rewrite's tools":
    check registeredAuthoredNativeBuildDeps("nimlspSource") ==
      NimlspNativeBuildDeps
    for tool in ["nim >=2.3", "gzip", "grep", "sed"]:
      check tool in NimlspNativeBuildDeps
    check registeredRuntimeDeps("nimlspSource").len == 0
    check registeredBuildDeps("nimlspSource") == @["pcre", "zstd"]
    let artifacts = registeredArtifacts("nimlspSource")
    check artifacts.mapIt(it.artifactName) == @["nimlsp"]
    check artifacts[0].kind == dakExecutable

  test "compiles against the fork's nimsuggest and the vendored modules":
    let script = nimlspBuildScript("/b", "/s", "/p/usr", "/z/usr")
    for flag in ["-d:release", "-d:explicitSourcePath=/b/src/nim",
                 "--path:/b/src/nim", "--path:/b/src/jsonschema/src",
                 "--path:/b/src/ast_pattern_matching/src",
                 "--path:/b/src/asynctools", "--lib:/b/src/nim/lib",
                 "--path:/b/src/nim/dist/codetracer-trace-format-nim/src",
                 "--path:/b/src/nim/dist/nim-stew",
                 "--path:/b/src/nim/dist/nim-results", "--mm:orc",
                 "--skipParentCfg", "-o:/b/destdir/usr/nim/bin/nimlsp",
                 "src/nimlsp.nim"]:
      check ("'" & flag & "'") in script
    check "markAndSweep" notin script

  test "the default Nim prefix is the installed binary's, or the build stops":
    let script = nimlspBuildScript("/b", "/s", "/p/usr", "/z/usr")
    let main = "'/b/src/nimlsp/src/nimlsp.nim'"
    let rewrite = script.find("sed -i ")
    check rewrite > 0
    check script.find("grep -qxF 'var nimpath = explicitSourcePath' " &
      main) in 0 ..< rewrite
    check script.find("grep -qxF 'var nimpath = getAppDir().parentDir' " &
      main) > rewrite
    check script.find("'nim' 'c'") > rewrite
    check script.startsWith("set -e; ")

  test "stages a Nim prefix with a relative command link":
    let script = nimlspBuildScript("/b", "/s", "/p/usr", "/z/usr")
    check ("'/b/src/nim/lib' '/b/src/nim/config' '/b/src/nim/dist' " &
      "'/b/destdir/usr/nim'/") in script
    check script.endsWith(
      "ln -s ../nim/bin/nimlsp '/b/destdir/usr/bin/nimlsp'")

suite "nimlspSource build block":
  test "registers the compile edge with the output its script writes":
    resetBuildActionRegistry()
    buildNimlspSourcePackage()
    let compile = compileAction("nimlsp")
    check compile.outputs.len == 1
    check compile.outputs[0].endsWith("/destdir/usr/nim/bin/nimlsp")
    # The declared output is the path the build program writes.
    check ("'-o:" & compile.outputs[0] & "'") in compile.argv[^1]
    check compile.toolIdentityRefs ==
      @NimPrefixToolBuildTools & @["grep", "sed"]
    check compile.deps.len == 10
    check compile.inputs.len == 10

  test "declares exactly the tools its edges run":
    resetBuildActionRegistry()
    buildNimlspSourcePackage()
    let declared = toolNames(
      registeredAuthoredNativeBuildDeps("nimlspSource"))
    let used = usedTools()
    for tool in declared:
      checkpoint("declared but run by no edge: " & tool)
      check tool in used
    for tool in used:
      checkpoint("run but not declared: " & tool)
      check tool in declared

suite "nimlspSource libraries":
  test "links the catalog's PCRE1 and zstd, with their lib/ as run path":
    # The fork's compiler modules link libzstd and use std/re; without this
    # the linker takes the build host's libzstd and the loader the run
    # host's libpcre.
    let script = nimlspBuildScript("/b", "/s", "/p/usr", "/z/usr")
    for flag in ["-d:usePcreHeader",
                 "--passC:-Wno-error=incompatible-pointer-types",
                 "--passC:-I/p/usr/include", "--passL:-L/p/usr/lib",
                 "--passL:-lpcre", "--passL:-Wl,-rpath,/p/usr/lib",
                 "--passC:-I/z/usr/include", "--passL:-L/z/usr/lib",
                 "--passL:-lzstd", "--passL:-Wl,-rpath,/z/usr/lib"]:
      check ("'" & flag & "'") in script
    resetBuildActionRegistry()
    buildNimlspSourcePackage()
    let compiled = compileAction("nimlsp").argv[^1]
    for (dep, lib) in [("pcre", "pcre"), ("zstd", "zstd")]:
      check ("'--passL:-L" & sourcePackageInstallPath(dep, "usr", "lib") &
        "'") in compiled
      check ("'--passL:-Wl,-rpath," &
        sourcePackageInstallPath(dep, "usr", "lib") & "'") in compiled
      check ("'--passL:-l" & lib & "'") in compiled

  test "stops before compiling when a linked sibling is not built":
    # Without the checks, gcc would take a host libpcre or libzstd from its
    # default search paths when a sibling's directories do not exist.
    let script = nimlspBuildScript("/b", "/s", "/p/usr", "/z/usr")
    let compileAt = script.find("'nim' 'c'")
    for guard in ["test -f '/p/usr/include/pcre.h' && " &
                    "test -e '/p/usr/lib/libpcre.so' || {",
                  "test -f '/z/usr/include/zstd.h' && " &
                    "test -e '/z/usr/lib/libzstd.so' || {"]:
      check guard in script
      check script.find(guard) in 0 ..< compileAt
