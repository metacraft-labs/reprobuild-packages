## The onefetch from-source recipe: the pinned crate, its vendored closure
## (gix, no libgit2) and the C compiler its one `-sys` crate needs.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "onefetch source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("onefetchSource")
    check spec.url ==
      "https://static.crates.io/crates/onefetch/onefetch-3.3.0.crate"
    check spec.url == OnefetchCrateUrl
    check spec.hashHex == OnefetchCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the release it realizes":
    let versions = registeredVersions("onefetchSource")
    check versions.len == 1
    check versions[0].version == OnefetchVersion
    # Upstream tags carry no `v` prefix.
    check versions[0].sourceRevision == OnefetchVersion
    check versions[0].sourceUrl == OnefetchCrateUrl

  test "declares the Rust toolchain and the C compiler zstd-sys uses":
    check registeredAuthoredNativeBuildDeps("onefetchSource") ==
      @OnefetchNativeBuildDeps
    check registeredRuntimeDeps("onefetchSource").len == 0

  test "publishes the onefetch command":
    let artifacts = registeredArtifacts("onefetchSource")
    check artifacts.mapIt(it.artifactName) == @["onefetch"]
    check artifacts[0].kind == dakExecutable

suite "onefetch vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == OnefetchCrateCount

  test "every entry is a full crates.io pin, once":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.allIt(it.name != "onefetch")

  test "reads git through gix, with no libgit2 or CMake-built crate":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.name == "gix")
    check plan.allIt(it.name notin ["libgit2-sys", "git2", "cmake",
      "libz-ng-sys", "openssl-sys"])
    # The one C build: the reason `gcc` is declared.
    check plan.anyIt(it.name == "zstd-sys")
