## The `broot` from-source recipe.
##
## Pinned here: the crates.io source and its digest, the single command,
## the configurables and their defaults (Nixpkgs': clipboard on, sixel
## off), and the finding that the closure binds no C library. broot moved
## from libgit2 to gix in 1.60; a lock that brought `libgit2-sys` back
## would need C libraries this recipe does not declare.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "broot source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("brootSource")
    check spec.url == BrootCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/broot/broot-1.62.0.crate"
    check spec.hashHex ==
      "48de10bb88c65ff7292e3a8c76aa5e3cf8f7125cbf0481809213b5863152171d"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("brootSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "brootSource"
    check artifacts[0].artifactName == "broot"
    check artifacts[0].kind == dakExecutable

  test "declares cargo, rustc and the linker driver, and no C library":
    let deps = registeredNativeBuildDeps("brootSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    let all = deps & registeredBuildDeps("brootSource")
    for absent in ["libgit2", "zlib", "openssl", "pkg-config", "oniguruma"]:
      check not all.anyIt(it.startsWith(absent))

  test "the default build is Nixpkgs': clipboard on, sixel off":
    check readConfigurable[bool](BrootClipboardKey)
    check not readConfigurable[bool](BrootSixelKey)
    check brootConfiguredFeatures() == @["clipboard"]

  test "each configurable maps to its cargo feature":
    check brootFeatures(false, false).len == 0
    check brootFeatures(true, false) == @["clipboard"]
    check brootFeatures(false, true) == @["sixel"]
    check brootFeatures(true, true) == @["clipboard", "sixel"]

suite "broot vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 497

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "broot"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "git support is gix, not libgit2":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "gix" in names
    for absent in ["git2", "libgit2-sys", "libz-sys", "openssl-sys",
                   "onig_sys"]:
      check absent notin names
