## The `uv` from-source recipe: the pinned sdist, the two commands, the
## declared toolchain, the feature options and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "uv source recipe":
  test "pins upstream's PyPI sdist":
    let spec = registeredFetchSpec("uvSource")
    check spec.url == UvSdistUrl
    check spec.url.startsWith("https://files.pythonhosted.org/")
    check spec.url.endsWith("/uv-" & UvVersion & ".tar.gz")
    check spec.hashHex == UvSdistSha256
    check spec.extractStrip == 1

  test "publishes uv and uvx":
    let artifacts = registeredArtifacts("uvSource")
    check artifacts.mapIt(it.artifactName) == @["uv", "uvx"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable

  test "declares the Rust toolchain at the workspace's rust-version":
    let deps = registeredNativeBuildDeps("uvSource")
    check "cargo >=1.98" in deps
    check "rustc >=1.98" in deps

  test "declares the C toolchain jemalloc's own build needs":
    let deps = registeredNativeBuildDeps("uvSource")
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it == "make" or it.startsWith("make "))

  test "builds the bundled C rather than claiming catalog libraries":
    # zstd, aws-lc and jemalloc are compiled from the crates' own sources,
    # so none of them is a dependency, and aws-lc-sys's cc builder needs no
    # cmake.
    let deps = registeredNativeBuildDeps("uvSource") &
      registeredBuildDeps("uvSource")
    for absent in ["cmake", "zstd", "aws-lc", "jemalloc", "openssl", "python"]:
      check not deps.anyIt(it.startsWith(absent))

suite "uv feature options":
  test "the configurables are registered with the distributors' defaults":
    check UvPerformanceConfigKey in registeredConfigKeys()
    check UvSelfUpdateConfigKey in registeredConfigKeys()
    check readConfigurable[bool](UvPerformanceConfigKey) == true
    check readConfigurable[bool](UvSelfUpdateConfigKey) == false
    check uvFeaturesRequested() == @["performance"]

  test "the default feature set never carries the test-only defaults":
    check "test-defaults" notin uvCargoFeatures()
    check uvCargoFeatures(performance = false) == newSeq[string]()
    check uvCargoFeatures(selfUpdate = true) == @["performance", "self-update"]

  test "overriding selfUpdate adds the feature":
    setConfigurable[bool](UvSelfUpdateConfigKey, true)
    try:
      check uvFeaturesRequested() == @["performance", "self-update"]
    finally:
      resetConfigurable(UvSelfUpdateConfigKey)
    check uvFeaturesRequested() == @["performance"]

suite "uv vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 681 lock entries less the 87 workspace members.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 594

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "uv"
      check not entry.name.startsWith("uv-")

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    # Matched on the directory name: the manifest reader recovers a crate's
    # name by splitting at the last '-', which misreads a version whose
    # build metadata holds one (tikv-jemalloc-sys `0.6.1+5.3.0-1-g...`).
    # The vendor step only uses the directory name, so the build is not
    # affected.
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(it.directoryName)
    proc vendored(name: string): bool =
      dirs.anyIt(it.startsWith(name & "-") and it.len > name.len + 1 and
        it[name.len + 1] in {'0'..'9'})
    for present in ["tikv-jemalloc-sys", "zstd-sys", "aws-lc-sys", "ring",
                    "blake3"]:
      check vendored(present)
    check not vendored("openssl-sys")
