## Contract test for the `typescript-language-server` from-source recipe.
##
## It checks the recipe's declarations and that the committed build closure
## covers the committed lock; it does not build the bundle.

import std/[json, os, sets, strutils, unittest]

import repro_project_dsl
import ./repro

const Here = currentSourcePath().parentDir

proc manifestEntries(): seq[(string, string, string)] =
  for line in lines(Here / "npm-build-closure.manifest"):
    if line.len == 0 or line.startsWith("#"):
      continue
    let fields = line.splitWhitespace()
    doAssert fields.len == 3, "manifest line: " & line
    result.add((fields[0], fields[1], fields[2]))

suite "typescript-language-server source recipe":
  test "pins upstream's v6.1.0 tag archive":
    let spec = registeredFetchSpec("typescriptLanguageServerSource")
    check spec.url ==
      "https://github.com/typescript-language-server/typescript-language-server/archive/refs/tags/v6.1.0.tar.gz"
    check spec.hashHex ==
      "6d02386bedfc0cc014a702ab6b176d44ac7a8eef84adb19a1661229178418797"
    check spec.extractStrip == 1

  test "publishes the single launcher":
    let artifacts = registeredArtifacts("typescriptLanguageServerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "typescript-language-server"
    check artifacts[0].kind == dakExecutable

  test "builds with node and npm only":
    var sawNode, sawNpm = false
    for dep in registeredNativeBuildDeps("typescriptLanguageServerSource"):
      if dep.startsWith("node "): sawNode = true
      if dep.startsWith("npm "): sawNpm = true
      check not dep.startsWith("pnpm")
      check not dep.startsWith("yarn")
    check sawNode
    check sawNpm

  test "the committed lock is the tag's package at 6.1.0":
    let lock = parseFile(Here / "npm-build-closure.package-lock.json")
    check lock["lockfileVersion"].getInt == 3
    let root = lock["packages"][""]
    check root["name"].getStr == "typescript-language-server"
    check root["version"].getStr == TypescriptLanguageServerVersion

  test "the build closure pins every archive the lock resolves":
    let lock = parseFile(Here / "npm-build-closure.package-lock.json")
    var pinned = initHashSet[string]()
    for (path, sha, url) in manifestEntries():
      check sha.len == 64
      check url.startsWith("https://registry.npmjs.org/")
      pinned.incl(path & " " & url)
    var resolved = 0
    for key, entry in lock["packages"]:
      if key.len == 0 or entry.hasKey("link") or not entry.hasKey("resolved"):
        continue
      inc resolved
      check (key & " " & entry["resolved"].getStr) in pinned
    check resolved == pinned.len
    check resolved == 220
