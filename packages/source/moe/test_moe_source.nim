## The `moe` recipe: the release and the locked part of its nimble closure
## are pinned to verifiable digests, the compile sees only that closure and
## embeds no repository's hash, and ncurses is a run-time dependency.

import std/[os, strutils, unittest]

import repro_project_dsl

import ../nimble_vendor
import ./repro

let closure = parseNimbleVendorManifest(
  readFile(currentSourcePath().parentDir / NimbleVendorManifestName))

suite "moeSource":
  test "pins release 0.4.0 by commit and archive digest":
    check MoeSource.version == "v0.4.0"
    check MoeTreeId.len == 40
    validateNimbleSource(MoeSource)

  test "the manifest pins the locked packages the compile imports":
    var names: seq[string]
    for dep in closure:
      names.add(dep.name)
    check names == @["chronos", "jsony", "ncurses", "parsetoml", "regex",
                     "results", "stew", "unicodedb"]
    # Imported only by modules moe does not import; not fetched.
    for unused in ["bearssl", "httputils", "unittest2"]:
      check unused notin names

  test "declares the Nim fork and the fetch tools to build, ncurses to run":
    let nativeDeps = registeredNativeBuildDeps("moeSource")
    for tool in ["nim >=2.3", "gcc >=11", "git", "sha256sum", "tar", "mv"]:
      check tool in nativeDeps
    check "ncurses" in registeredRuntimeDeps("moeSource")

  test "compiles with only the pinned closure and no repository's hash":
    let script = nimApplicationScript("/r", "/r/b", MoeApplication, closure,
      @[])
    let exportAt = script.find("export GIT_DIR='/dev/null'")
    check exportAt >= 0
    check exportAt < script.find("'nim' 'c'")
    for word in ["'--noNimblePath'", "'-d:release'", "'--out:/r/b/moe'",
                 "'/r/" & NimbleSourcesSubdir & "/moe/src/moe.nim'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/ncurses'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/regex/src'"]:
      check word in script
