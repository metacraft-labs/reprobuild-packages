## The `nim-atlas` recipe: atlas, sat and the fork's compiler sources pinned
## by commit, and a compile that repeats upstream's root `config.nims`.

import std/[strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source
import ./repro

suite "nimAtlasSource":
  test "every archive is a GitHub commit archive with a 64-hex digest":
    check NimAtlasProgram.archives.len == 5
    for source in NimAtlasProgram.archives:
      check source.archive.sha256.len == 64
      check source.archive.stripComponents == 1
      check source.archive.url.startsWith("https://github.com/")
    check NimAtlasRevision in NimAtlasProgram.archives[0].archive.url
    check NimAtlasSatRevision in NimAtlasProgram.archives[1].archive.url

  test "the compiler sources are the fork the nim-fork recipe builds":
    let compiler = NimAtlasProgram.archives[2]
    check compiler.archive.url ==
      "https://github.com/metacraft-labs/nim/archive/" &
      NimAtlasCompilerRevision & ".tar.gz"
    check compiler.searchPath == "deps/nim"
    # The compiler modules import these two by relative path.
    check NimAtlasProgram.archives[3].dest == "deps/nim/dist/nimony"
    check NimAtlasProgram.archives[4].dest == "deps/nim/dist/checksums"
    check NimAtlasProgram.archives[3].searchPath == ""

  test "declares the fork, the fetch tools and OpenSSL at run time":
    let nativeDeps = registeredNativeBuildDeps("nimAtlasSource")
    for tool in ["nim >=2.3", "gcc >=11", "curl", "sha256sum", "tar", "gzip",
                 "mv"]:
      check tool in nativeDeps

  test "the build program compiles atlas and atlas-run with upstream's flags":
    let script = nimProgramBuildScript(NimAtlasProgram, "/b", "/s")
    check "cp -a '/s/sat' '/b/tree/deps/sat';" in script
    for flag in ["-d:ssl", "-d:useMalloc", "--mm:atomicArc", "--threads:on",
                 "--path:/b/tree/deps/sat/src", "--path:/b/tree/deps/nim",
                 NimAtlasRunpath,
                 "--typeHashPathMap:/b/tree/=/nim-atlas/",
                 "--out:/b/destdir/usr/bin/atlas", "src/atlas.nim",
                 "--out:/b/destdir/usr/bin/atlas-run", "src/atlasrun.nim"]:
      check ("'" & flag.replace("'", "'\\''") & "'") in script
