## Contract test for the `trippy` from-source recipe.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

const Pkg = "trippySource"

suite "trippy source recipe":
  test "pins the crates.io release by crates.io's checksum":
    let spec = registeredFetchSpec(Pkg)
    check spec.url ==
      "https://static.crates.io/crates/trippy/trippy-0.13.0.crate"
    check spec.hashHex ==
      "d3086a737a738e1518ccb22be3c86577dca03fd433f78214f219cff1f3ce957a"
    check spec.extractStrip == 1

  test "publishes the trip command":
    let artifacts = registeredArtifacts(Pkg)
    check artifacts.len == 1
    check artifacts[0].artifactName == "trip"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, a linker driver and the crate unpackers":
    let deps = registeredNativeBuildDeps(Pkg)
    for name in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      var found = false
      for dep in deps:
        if dep == name or dep.startsWith(name & " "):
          found = true
      check found
    check registeredBuildDeps(Pkg).len == 0
    check registeredRuntimeDeps(Pkg).len == 0

suite "trippy vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 269 registry crates in the `Cargo.lock` the 0.13.0 crate ships.
    check parseVendorManifest(readFile(manifestPath)).len == 269

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the TUI library is the same release and the binary crate is absent":
    var tui = 0
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "trippy"
      if entry.name == "trippy-tui":
        inc tui
        check entry.version == "0.13.0"
    check tui == 1

  test "nothing repeats and no TLS or C library is compiled":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
      check entry.name notin ["ring", "openssl-sys", "aws-lc-sys", "libz-sys",
        "zstd-sys"]
