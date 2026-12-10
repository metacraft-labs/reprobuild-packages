## The `mask` from-source recipe: what it fetches, what it publishes, and the
## shape of its vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "mask source recipe":
  test "pins the crates.io release by its published checksum":
    let spec = registeredFetchSpec("maskSource")
    check spec.url == "https://static.crates.io/crates/mask/mask-0.11.7.crate"
    check spec.url == MaskCrateUrl
    check spec.hashHex == MaskCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("maskSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "maskSource"
    check artifacts[0].artifactName == "mask"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C driver rustc links through":
    let deps = registeredNativeBuildDeps("maskSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["libclang", "cmake", "perl", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))

suite "mask vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 94

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate being built is not in its own closure, its parser is":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "mask" notin names
    # The maskfile parser, published as its own crate.
    check "mask-parser" in names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "nothing in the closure compiles C":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for absent in ["cc", "cmake", "bindgen", "ring"]:
      check absent notin names
