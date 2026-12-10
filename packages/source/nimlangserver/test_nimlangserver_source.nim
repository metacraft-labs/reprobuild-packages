## The `nimlangserver` recipe: the tag and its whole `nimble.lock` pinned by
## commit, with the two C submodules placed inside the packages that name
## them.

import std/[strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source
import ./repro

suite "nimlangserverSource":
  test "the tag, 20 locked packages and 2 C trees are pinned":
    check NimlangserverRevision in
      NimlangserverProgram.archives[0].archive.url
    check NimlangserverProgram.archives.len == 23
    var onPath = 0
    for source in NimlangserverProgram.archives:
      check source.archive.sha256.len == 64
      check source.archive.stripComponents == 1
      check source.archive.url.startsWith("https://github.com/")
      if source.searchPath.len > 0: inc onPath
    check onPath == 20

  test "the C trees follow the packages they belong to":
    var seen: seq[string]
    for source in NimlangserverProgram.archives:
      if source.dest.endsWith("/csources"):
        check source.dest.split('/')[0 .. 1].join("/") in seen
      seen.add(source.dest)

  test "declares Nim 2.2.12 or later 2.2, and the fetch tools":
    let nativeDeps = registeredNativeBuildDeps("nimlangserverSource")
    check "nim >=2.3" notin nativeDeps
    for tool in ["nim >=2.2.12 <2.3", "gcc >=11", "sh", "curl", "sha256sum",
                 "tar", "gzip", "mv"]:
      check tool in nativeDeps

  test "the build program compiles the entry point at the tree root":
    let script = nimProgramBuildScript(NimlangserverProgram, "/b", "/s")
    for flag in ["--path:/b/tree/deps/chronos",
                 "--path:/b/tree/deps/regex/src",
                 "--out:/b/destdir/usr/bin/nimlangserver",
                 "nimlangserver.nim"]:
      check ("'" & flag & "'") in script
    # A stock Nim knows no `--typeHashPathMap`.
    check "--typeHashPathMap" notin script
