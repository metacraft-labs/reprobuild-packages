## What the Nim developer tools' recipes share (`nim_tool_sources.nim`):
## they build from the catalog's Nim fork, the tree and `dist/` archives the
## `nim-fork` recipe pins; every tool compile skips the builder's
## configuration, compiles against the tree's own standard library and
## hashes types independently of where the build tree is; and a tool's Nim
## prefix is laid out as `nim-fork` lays out its own.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch
import repro_dsl_stdlib/packages/nim as stdlibNim

import ./nim_tool_sources
import "./nim-fork/repro" as nimFork
import "../interfaces/nimsuggest/repro" as nimsuggestInterface
import "../interfaces/nimpretty/repro" as nimprettyInterface
import "../interfaces/nimgrep/repro" as nimgrepInterface
import "../interfaces/nimlsp/repro" as nimlspInterface

suite "Nim tool sources":
  test "the tree is the nim-fork recipe's, with its dist archives":
    check NimToolsNimVersion == nimFork.NimForkVersion
    check NimToolsNimRevision == nimFork.NimForkRevision
    check NimToolsNimSource == nimFork.NimForkSource
    check NimToolsNimDist == nimFork.NimForkDist
    check NimToolsNimRepository & "/archive/" & NimToolsNimRevision &
      ".tar.gz" == NimToolsNimSource.url
    let archives = nimToolsNimArchives()
    check archives.len == 6
    check archives[0] == nimFork.NimForkSource
    for i in 0 ..< nimFork.NimForkDist.len:
      check archives[i + 1] == nimFork.NimForkDist[i][1]

  test "the fetches' decompressor is declared beside the compiler":
    for tool in ["nim >=2.3", "gcc >=11", "curl", "sha256sum", "tar", "gzip",
                 "mv"]:
      check tool in NimToolNativeBuildDeps
    check "xz" notin NimToolNativeBuildDeps

  test "a compile skips the builder's config and uses the tree's library":
    let command = nimToolCompile("/b/src/nim", "/b/src", "/b/src/nim",
      "/b/nimcache", "bin/tool", "tools/tool.nim", ["-d:release"])
    check command.startsWith("(cd '/b/src/nim' && 'nim' 'c' '-d:release' ")
    for flag in ["--skipUserCfg", "--skipParentCfg", "--noNimblePath",
                 "--lib:/b/src/nim/lib", "--nimcache:/b/nimcache",
                 "--typeHashPathMap:/b/src/=/src/", "-o:bin/tool"]:
      check ("'" & flag & "'") in command
    check command.endsWith("'tools/tool.nim'); ")

  test "the tree is assembled as nim-fork assembles it":
    let setup = nimTreeSetup("/s", "/b/src/nim")
    check setup.startsWith(
      "mkdir -p '/b/src/nim/dist'; cp -a '/s/nim'/. '/b/src/nim'/; ")
    for (dir, archive) in nimFork.NimForkDist:
      check ("cp -a '/s/" & archive.name & "' '/b/src/nim/dist/" & dir &
        "'; ") in setup
    check nimToolVendoredPathFlags("/t") == @[
      "--path:/t/dist/codetracer-trace-format-nim/src",
      "--path:/t/dist/nim-stew", "--path:/t/dist/nim-results"]

  test "a tool's Nim prefix holds what nim-fork's holds, staged the same way":
    # nim-fork stages `<tree>/{lib,config,dist}` into `destdir/usr/nim`; a
    # tool's prefix must carry the same three, so that install trees merged
    # into one prefix agree on every path they share.
    let fork = nimFork.nimForkBuildScript("/b", "/s", "/b/nimcache", @[], "")
    let stage = nimRuntimeTreeStage("/b/tree", "/b/destdir/usr/nim")
    check "cp -a '/b/tree/lib' '/b/tree/config' '/b/tree/dist' " &
      "'/b/destdir/usr/nim'/; " in stage
    check "cp -a '/b/tree/lib' '/b/tree/config' '/b/tree/dist' " &
      "'/b/destdir/usr/nim'/; " in fork
    check "find '/b/destdir/usr/nim' -xtype l -delete; " in stage
    check "find '/b/destdir/usr/nim' -xtype l -delete; " in fork

  test "a linked library comes from its install tree, which is the run path":
    check nimToolLinkFlags("/p/usr", "pcre") == @["--passC:-I/p/usr/include",
      "--passL:-L/p/usr/lib", "--passL:-lpcre", "--passL:-Wl,-rpath,/p/usr/lib"]
    check "-d:usePcreHeader" in NimToolPcreDefines

  test "a linked sibling that was not built stops the build":
    check nimToolLibraryCheck("/p/usr", "pcre.h", "pcre") ==
      "test -f '/p/usr/include/pcre.h' && test -e '/p/usr/lib/libpcre.so' " &
      "|| { echo 'missing /p/usr/include/pcre.h or /p/usr/lib/libpcre.so: " &
      "build the pcre recipe first' >&2; exit 1; }; "

  test "a shell word survives a single quote":
    check shellQuote("a'b") == "'a'\\''b'"

suite "Nim tool identities":
  test "the standard library's nim offers the same commands under its own name":
    # The overlap the interfaces' headers document: `nim`'s Linux archive
    # arm exports these commands, as package `nim`, not as packages of
    # their own names.
    let nim = registeredPackages().filterIt(it.packageName == "nim")
    check nim.len == 1
    let linux = nim[0].tarballProvisioning.filterIt(
      it.url.endsWith("-linux_x64.tar.xz"))
    check linux.len == 1
    for tool in ["nimsuggest", "nimpretty", "nimgrep"]:
      check ("bin/" & tool) in linux[0].detail.extraExecutables

  test "each tool's identity is declared once, by its interface":
    for tool in ["nimsuggest", "nimpretty", "nimgrep", "nimlsp"]:
      checkpoint(tool)
      check registeredPackages().filterIt(it.packageName == tool).len == 1
