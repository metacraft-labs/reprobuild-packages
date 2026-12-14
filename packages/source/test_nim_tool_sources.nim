## What the Nim developer tools' recipes share (`nim_tool_sources.nim`): the
## Nim release they build from is pinned by upstream's published digest, and
## every tool compile skips the builder's configuration, compiles against
## the release's own standard library and hashes types independently of
## where the build tree is.

import std/[strutils, unittest]

import repro_dsl_stdlib/operations/pinned_fetch

import ./nim_tool_sources

suite "Nim tool sources":
  test "the Nim release is upstream's 2.4.2 source archive":
    check NimToolsNimVersion == "2.4.2"
    check NimToolsNimTag == "v2.4.2"
    check NimToolsNimSource.url ==
      "https://nim-lang.org/download/nim-2.4.2.tar.xz"
    check NimToolsNimSource.kind == pakTarball
    check NimToolsNimSource.stripComponents == 1
    check NimToolsNimSource.sha256 ==
      "b28bf4da1fce46dba9d16685c981b3d5e98de8db1b60d66f279b0bd2af2d8211"

  test "the fetch's decompressor is declared beside the compiler":
    for tool in ["nim >=2.3", "gcc >=11", "curl", "sha256sum", "tar", "xz",
                 "mv"]:
      check tool in NimToolNativeBuildDeps

  test "a compile skips the builder's config and uses the release's library":
    let command = nimToolCompile("/b/src/nim", "/b/src", "/b/src/nim",
      "/b/nimcache", "bin/tool", "tools/tool.nim", ["-d:release"])
    check command.startsWith("(cd '/b/src/nim' && 'nim' 'c' '-d:release' ")
    for flag in ["--skipUserCfg", "--skipParentCfg", "--noNimblePath",
                 "--lib:/b/src/nim/lib", "--nimcache:/b/nimcache",
                 "--typeHashPathMap:/b/src/=/src/", "-o:bin/tool"]:
      check ("'" & flag & "'") in command
    check command.endsWith("'tools/tool.nim'); ")

  test "the release is copied whole and its run-time tree staged":
    check nimTreeSetup("/s", "/b/src/nim") ==
      "mkdir -p '/b/src/nim'; cp -a '/s/nim'/. '/b/src/nim'/; "
    let stage = nimRuntimeTreeStage("/b/src/nim", "/b/destdir/usr/nim")
    check "cp -a '/b/src/nim/lib' '/b/src/nim/config' '/b/destdir/usr/nim'/" in
      stage
    check "find '/b/destdir/usr/nim' -xtype l -delete" in stage

  test "a shell word survives a single quote":
    check shellQuote("a'b") == "'a'\\''b'"
