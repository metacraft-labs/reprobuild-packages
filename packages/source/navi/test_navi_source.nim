## The `navi` from-source recipe: the crates.io pin, the feature set it
## mirrors from nixpkgs, the toolchain it declares and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "navi source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("naviSource")
    check spec.url ==
      "https://static.crates.io/crates/navi/navi-2.24.0.crate"
    check spec.hashHex == NaviCrateSha256
    check spec.hashHex ==
      "f34c1bb044007957e74ab225c01efa9de45a73329968626efa0c48b5395a1da9"
    check spec.extractStrip == 1
    check NaviVersion == "2.24.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("naviSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "naviSource"
    check artifacts[0].artifactName == "navi"
    check artifacts[0].kind == dakExecutable

  test "builds the feature set it documents":
    check NaviFeatures.len == 0

  test "declares the Rust toolchain its manifest requires":
    let deps = registeredNativeBuildDeps("naviSource")
    check "cargo >=1.81" in deps
    check "rustc >=1.81" in deps
    # rustc links through `cc` from PATH.
    check deps.anyIt(it.startsWith("gcc"))
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for absent in ["go", "cmake", "meson", "protobuf", "protoc", "nasm"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))

  test "leaves the finder to the profile until fzf has a realization":
    # A declared dependency is resolved when the recipe is built, and the
    # catalog's `fzf` identity has no realization yet.
    check not NaviWithFzf
    check "fzf" notin registeredRuntimeDeps("naviSource")

suite "navi vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # Every crates.io package of the `Cargo.lock` inside the `.crate`.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 132

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "navi"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" notin names
