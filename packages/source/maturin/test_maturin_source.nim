## The `maturin` from-source recipe: the pinned crate, the one command, the
## declared toolchain, the feature options and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "maturin source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("maturinSource")
    check spec.url == MaturinCrateUrl
    check spec.url.endsWith("/maturin-" & MaturinVersion & ".crate")
    check spec.hashHex == MaturinCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("maturinSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "maturin"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the crate's rust-version":
    let deps = registeredNativeBuildDeps("maturinSource")
    check "cargo >=1.89" in deps
    check "rustc >=1.89" in deps
    check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the C compiler":
    let deps = registeredNativeBuildDeps("maturinSource") &
      registeredBuildDeps("maturinSource")
    for absent in ["make", "cmake", "openssl", "python", "zig"]:
      check not deps.anyIt(it.startsWith(absent))

suite "maturin feature options":
  test "the configurables are registered with Nixpkgs's defaults":
    check MaturinFullConfigKey in registeredConfigKeys()
    check MaturinRustlsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](MaturinFullConfigKey) == true
    check readConfigurable[bool](MaturinRustlsConfigKey) == true
    check maturinFeaturesRequested() == @["full", "rustls"]

  test "both off is Spack's minimal build":
    check maturinCargoFeatures(full = false, rustls = false) ==
      newSeq[string]()
    check "native-tls" notin maturinCargoFeatures()

  test "overriding full drops the full feature set":
    setConfigurable[bool](MaturinFullConfigKey, false)
    try:
      check maturinFeaturesRequested() == @["rustls"]
    finally:
      resetConfigurable(MaturinFullConfigKey)
    check maturinFeaturesRequested() == @["full", "rustls"]

suite "maturin vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 475 lock entries less maturin itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 474

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "maturin"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(it.directoryName)
    proc vendored(name: string): bool =
      dirs.anyIt(it.startsWith(name & "-") and it.len > name.len + 1 and
        it[name.len + 1] in {'0'..'9'})
    for present in ["zstd-sys", "lzma-sys", "ring", "psm"]:
      check vendored(present)
    # Locked, but only reached through the `native-tls` feature, which
    # this recipe does not offer.
    check vendored("openssl-sys")
