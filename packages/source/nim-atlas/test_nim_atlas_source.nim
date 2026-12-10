## The `nim-atlas` recipe: atlas 0.17.2 and the sat commit its lock file
## pins, built with atlas's own switches against the Nim 2.4.2 release whose
## parser it links, into `atlas` and `atlas-run`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ../nim_tool_sources
import ./repro

suite "nimAtlasSource":
  test "pins atlas 0.17.2 and sat to 64-hex digests":
    check NimAtlasRevision.len == 40
    check NimAtlasRevision in NimAtlasSource.url
    check "e63eaea8baf00bed8bcd5a29ffd8823abb265b39" in NimAtlasSat.url
    for archive in nimAtlasArchives():
      check archive.sha256.len == 64
      check archive.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check archive.stripComponents == 1
    check nimAtlasArchives().mapIt(it.name) == @["atlas", "sat", "nim"]
    let versions = registeredVersions("nimAtlasSource")
    check versions.len == 1
    check versions[0].version == "0.17.2"
    check versions[0].version == NimAtlasVersion
    check versions[0].sourceRevision == NimAtlasRevision

  test "declares both programs, OpenSSL and git":
    check registeredAuthoredNativeBuildDeps("nimAtlasSource") ==
      NimAtlasNativeBuildDeps
    check "gzip" in NimAtlasNativeBuildDeps
    check registeredRuntimeDeps("nimAtlasSource") == @NimAtlasRuntimeDeps
    check registeredRuntimeDeps("nimAtlasSource") == @["openssl", "git"]
    let artifacts = registeredArtifacts("nimAtlasSource")
    check artifacts.mapIt(it.artifactName) == @["atlas", "atlas-run"]
    check artifacts.allIt(it.kind == dakExecutable)

  test "compiles both programs with atlas's switches and the release's parser":
    let script = nimAtlasBuildScript("/b", "/s")
    for flag in ["-d:release", "-d:ssl", "-d:useMalloc", "--mm:atomicArc",
                 "--threads:on", "--path:/b/src/sat/src", "--path:/b/src/nim",
                 "--lib:/b/src/nim/lib", "--skipParentCfg",
                 "-o:/b/destdir/usr/bin/atlas", "src/atlas.nim",
                 "-o:/b/destdir/usr/bin/atlas-run", "src/atlasrun.nim"]:
      check ("'" & flag & "'") in script
    check script.count("(cd '/b/src/atlas' && 'nim' 'c'") == 2
    for name in ["atlas", "sat", "nim"]:
      check ("cp -a '/s/" & name & "'/. '/b/src/" & name & "'/") in script
