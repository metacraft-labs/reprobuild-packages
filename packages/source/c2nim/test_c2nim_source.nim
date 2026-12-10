## The `c2nim` recipe: one pinned archive, no dependencies, and a compile
## that reads the program's own `c2nim.nims` but not this catalog's config.

import std/[strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source
import ./repro

suite "c2nimSource":
  test "the 0.9.19 tag's commit archive is pinned to a 64-hex digest":
    check C2nimRevision.len == 40
    check C2nimProgram.archives.len == 1
    let archive = C2nimProgram.archives[0].archive
    check archive.url == "https://github.com/nim-lang/c2nim/archive/" &
      C2nimRevision & ".tar.gz"
    check archive.sha256.len == 64
    check archive.stripComponents == 1

  test "declares the Nim fork and the pinned fetch's tools":
    let nativeDeps = registeredNativeBuildDeps("c2nimSource")
    for tool in ["nim >=2.3", "gcc >=11", "curl", "sha256sum", "tar", "gzip",
                 "mv"]:
      check tool in nativeDeps

  test "the build program compiles c2nim.nim into usr/bin":
    let script = nimProgramBuildScript(C2nimProgram, "/b", "/s")
    check "cp -a '/s/c2nim'/. '/b/tree'/;" in script
    for flag in ["--skipParentCfg", "--skipUserCfg", "--noNimblePath",
                 "-d:release", "--nimcache:/b/nimcache/c2nim",
                 "--typeHashPathMap:/b/tree/=/c2nim/",
                 "--out:/b/destdir/usr/bin/c2nim", "c2nim.nim"]:
      check ("'" & flag & "'") in script
    check "--path:" notin script
