## The `ttop` recipe: the release and its nimble closure are pinned to
## verifiable digests, and the compile sees only that closure and stamps
## the version `ttop --version` prints.

import std/[os, strutils, unittest]

import repro_project_dsl

import ../nimble_vendor
import ./repro

let closure = parseNimbleVendorManifest(
  readFile(currentSourcePath().parentDir / NimbleVendorManifestName))

suite "ttopSource":
  test "pins release 1.6.2 by commit and archive digest":
    check TtopSource.version == "v1.6.2"
    check TtopSource.commit.len == 40
    check TtopSource.sha256.len == 64
    check TtopTreeId.len == 40
    validateNimbleSource(TtopSource)

  test "the manifest pins exactly the closure ttop.nimble requires":
    var names: seq[string]
    for dep in closure:
      names.add(dep.name)
    check names == @["asciigraph", "illwill", "jsony", "parsetoml", "zippy"]
    for dep in closure:
      check dep.url.startsWith("https://github.com/")
    # The integer-keyed tables ttop serializes need inv2004's branch.
    check closure[2].url == "https://github.com/inv2004/jsony"

  test "declares the Nim fork, the C compiler and the fetch tools":
    let nativeDeps = registeredNativeBuildDeps("ttopSource")
    for tool in ["nim >=2.3", "gcc >=11", "git", "sha256sum", "tar", "mv"]:
      check tool in nativeDeps

  test "compiles with only the pinned closure and the release's version":
    let script = nimApplicationScript("/r", "/r/b", TtopApplication, closure,
      @[])
    for word in ["'--noNimblePath'", "'-d:release'",
                 "'-d:NimblePkgVersion=1.6.2'", "'--out:/r/b/ttop'",
                 "'/r/" & NimbleSourcesSubdir & "/ttop/src/ttop.nim'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/illwill'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/zippy/src'"]:
      check word in script
    check "cp '/r/b/ttop' '/r/b/destdir/usr/bin/ttop'" in script
