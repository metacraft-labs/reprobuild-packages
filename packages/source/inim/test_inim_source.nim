## The `inim` recipe: the release and its nimble closure are pinned to
## verifiable digests, the compile sees only that closure and gives cligen's
## `--version` the release's version, and the compiler INim drives is a
## declared run-time dependency.

import std/[os, strutils, unittest]

import repro_project_dsl

import ../nimble_vendor
import ./repro

let closure = parseNimbleVendorManifest(
  readFile(currentSourcePath().parentDir / NimbleVendorManifestName))

suite "inimSource":
  test "pins release 1.0.0 by commit and archive digest":
    check InimSource.version == "v1.0.0"
    check InimTreeId.len == 40
    validateNimbleSource(InimSource)

  test "the manifest pins exactly the closure inim.nimble requires":
    var names: seq[string]
    for dep in closure:
      names.add(dep.name)
    check names == @["cligen", "noise"]
    check closure[0].version == "1.9.5"
    check closure[1].version == "v0.1.10"

  test "declares the Nim fork and the fetch tools to build, nim to run":
    let nativeDeps = registeredNativeBuildDeps("inimSource")
    for tool in ["nim >=2.3", "gcc >=11", "sed", "grep", "git", "sha256sum",
                 "tar", "mv"]:
      check tool in nativeDeps
    let runtimeDeps = registeredRuntimeDeps("inimSource")
    check "nim" in runtimeDeps
    check "gcc >=11" in runtimeDeps

  test "compiles with only the pinned closure and the release's version":
    let script = nimApplicationScript("/r", "/r/b", InimApplication, closure,
      @[])
    for word in ["'--noNimblePath'", "'-d:release'",
                 "'-d:NimblePkgVersion=1.0.0'", "'--out:/r/b/inim'",
                 "'/r/b/tree/inim.nim'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/cligen'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/noise'"]:
      check word in script
    check "nimPreviewSlimSystem" notin script

  test "patches the version into a copy of the tree before the compile":
    let script = nimApplicationScript("/r", "/r/b", InimApplication, closure,
      @[])
    let copyAt = script.find("cp -a '/r/" & NimbleSourcesSubdir &
      "/inim/.' '/r/b/tree/'")
    let patchAt = script.find("(cd '/r/b/tree' && sed -i ")
    check copyAt >= 0
    check patchAt > copyAt
    check script.find("'nim' 'c'") > patchAt
    check "s/^  dispatch(main, /  clCfg.version = NimblePkgVersion\\n" in
      script
    check "grep -q '^  clCfg.version = NimblePkgVersion$' inim.nim" in script
    check "'/r/" & NimbleSourcesSubdir & "/inim/inim.nim'" notin script
