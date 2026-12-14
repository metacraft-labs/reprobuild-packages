## The `nimlsp` recipe: nimlsp 0.4.8 and its three vendored dependencies,
## built against the Nim fork's nimsuggest, with the default Nim
## prefix made relative to the installed binary.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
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
    let artifacts = registeredArtifacts("nimlspSource")
    check artifacts.mapIt(it.artifactName) == @["nimlsp"]
    check artifacts[0].kind == dakExecutable

  test "compiles against the fork's nimsuggest and the vendored modules":
    let script = nimlspBuildScript("/b", "/s")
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
    let script = nimlspBuildScript("/b", "/s")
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
    let script = nimlspBuildScript("/b", "/s")
    check ("'/b/src/nim/lib' '/b/src/nim/config' '/b/src/nim/dist' " &
      "'/b/destdir/usr/nim'/") in script
    check script.endsWith(
      "ln -s ../nim/bin/nimlsp '/b/destdir/usr/bin/nimlsp'")
