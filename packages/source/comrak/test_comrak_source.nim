## Interface and closure tests for the comrak source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "comrakSource source recipe":
  test "pins the crates.io release crate":
    let spec = registeredFetchSpec("comrakSource")
    check spec.url == ComrakCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/comrak/comrak-1.4.0.crate"
    check spec.hashHex == ComrakCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("comrakSource")
    check versions.len == 1
    check versions[0].version == ComrakVersion
    check versions[0].sourceRevision == "v" & ComrakVersion
    check versions[0].sourceUrl == ComrakCrateUrl
    check versions[0].sourceRepository == ComrakSourceRepository

  test "declares the Rust toolchain and the C compiler cc runs":
    let deps = registeredNativeBuildDeps("comrakSource")
    check "cargo >=1.89" in deps
    check "rustc >=1.89" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps
    # The bundled Oniguruma is built, so neither pkg-config nor a system
    # oniguruma is part of the interface.
    for absent in ["pkg-config", "oniguruma", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("comrakSource").len == 0
    check registeredRuntimeDeps("comrakSource").len == 0

  test "publishes the comrak command":
    let artifacts = registeredArtifacts("comrakSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "comrak"
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "comrakSource"

suite "comrak vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count matches the lockfile":
    # 171 lockfile packages: 170 from crates.io and comrak itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 170

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "comrak"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C is the one documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "onig_sys" in names
    check "cc" in names
