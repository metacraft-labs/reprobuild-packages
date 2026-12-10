## The `choose` from-source recipe: what it fetches, what it declares and
## the closure it vendors. These check the recipe's contract, not that a
## build of it succeeds.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "choose source recipe":
  test "pins the crates.io release by the checksum crates.io publishes":
    let spec = registeredFetchSpec("chooseSource")
    check spec.url == ChooseCrateUrl
    check spec.url.endsWith("/crates/choose/choose-1.3.7.crate")
    check spec.hashHex == ChooseCrateSha256
    check spec.extractStrip == 1
    check ChooseVersion == "1.3.7"

  test "publishes the single command":
    let artifacts = registeredArtifacts("chooseSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "choose"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, and the C driver where rustc links with it":
    let deps = registeredNativeBuildDeps("chooseSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "claims no C build tool the closure does not run":
    let deps = registeredNativeBuildDeps("chooseSource")
    for absent in ["nasm", "perl", "cmake", "clang", "go"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("chooseSource").len == 0

suite "choose vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned lockfile's":
    # 31 is the number of crates.io entries in upstream's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 31

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["choose"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    # Pure Rust on Linux: no build script in it runs a C compiler.
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for cCrate in ["cc", "cmake", "bindgen", "pkg-config"]:
      check cCrate notin names
