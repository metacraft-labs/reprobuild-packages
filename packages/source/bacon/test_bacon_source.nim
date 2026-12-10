## The `bacon` from-source recipe: what it fetches, what it publishes, the
## one build option it offers, and the shape of its vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "bacon source recipe":
  test "pins the crates.io release by its published checksum":
    let spec = registeredFetchSpec("baconSource")
    check spec.url == "https://static.crates.io/crates/bacon/bacon-3.26.0.crate"
    check spec.url == BaconCrateUrl
    check spec.hashHex == BaconCrateSha256
    check spec.hashHex.len == 64
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("baconSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "baconSource"
    check artifacts[0].artifactName == "bacon"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C driver rustc links through":
    let deps = registeredNativeBuildDeps("baconSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))

  test "does not claim ALSA: the sound feature is not offered":
    let deps = registeredNativeBuildDeps("baconSource") &
      registeredBuildDeps("baconSource")
    for absent in ["alsa-lib", "pkg-config", "pkgconf", "clang", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the default build enables no feature, as upstream's and Nixpkgs' do":
    check readConfigurable[bool](BaconWithClipboardKey) == false
    check baconFeatures(withClipboard = false).len == 0

  test "withClipboard turns on upstream's clipboard feature and nothing else":
    check baconFeatures(withClipboard = true) == @["clipboard"]

suite "bacon vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 359: every registry package of the `.crate`'s Cargo.lock, the
    # optional features' crates included.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 359

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "bacon"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the optional features' crates are pinned, the default build skips them":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    # `clipboard` and `sound`: present in the lockfile, so vendored, though
    # only `withClipboard` can turn one on.
    check "arboard" in names
    check "rodio" in names
    check "alsa-sys" in names
