## The `procs` from-source recipe: what it fetches, what it declares and
## the closure it vendors. These check the recipe's contract, not that a
## build of it succeeds.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "procs source recipe":
  test "pins the crates.io release by the checksum crates.io publishes":
    let spec = registeredFetchSpec("procsSource")
    check spec.url == ProcsCrateUrl
    check spec.url.endsWith("/crates/procs/procs-0.14.12.crate")
    check spec.hashHex == ProcsCrateSha256
    check spec.extractStrip == 1
    check ProcsVersion == "0.14.12"

  test "publishes the single command":
    let artifacts = registeredArtifacts("procsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "procs"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, and the C driver where rustc links with it":
    let deps = registeredNativeBuildDeps("procsSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "claims no C build tool the closure does not run":
    let deps = registeredNativeBuildDeps("procsSource")
    for absent in ["nasm", "perl", "cmake", "clang", "go"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("procsSource").len == 0

  test "the docker option defaults on, as upstream's default feature":
    check readConfigurable[bool](ProcsDockerKey) == true
    let on = procsCargoFeatures(true)
    check on.features.len == 0
    check not on.noDefaultFeatures

  test "turning docker off drops every default feature":
    let off = procsCargoFeatures(false)
    check off.features.len == 0
    check off.noDefaultFeatures

suite "procs vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned lockfile's":
    # 301 is the number of crates.io entries in upstream's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 301

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["procs"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the docker feature's crates are pinned":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "dockworker" in names
    check "tokio" in names
