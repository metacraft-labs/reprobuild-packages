## Contract test for the `bandwhich` from-source recipe.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

const Pkg = "bandwhichSource"

suite "bandwhich source recipe":
  test "pins the crates.io release by crates.io's checksum":
    let spec = registeredFetchSpec(Pkg)
    check spec.url ==
      "https://static.crates.io/crates/bandwhich/bandwhich-0.23.1.crate"
    check spec.hashHex ==
      "3b85de09875273af753083195f08b5b5d553e92afeea2666070627e8fcafce22"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts(Pkg)
    check artifacts.len == 1
    check artifacts[0].artifactName == "bandwhich"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, a linker driver and the crate unpackers":
    let deps = registeredNativeBuildDeps(Pkg)
    for name in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      var found = false
      for dep in deps:
        if dep == name or dep.startsWith(name & " "):
          found = true
      check found
    # Capture is AF_PACKET through pnet: no libpcap, no OpenSSL.
    check registeredBuildDeps(Pkg).len == 0
    check registeredRuntimeDeps(Pkg).len == 0

suite "bandwhich vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 296 registry crates in the `Cargo.lock` the 0.23.1 crate ships.
    check parseVendorManifest(readFile(manifestPath)).len == 296

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure and nothing repeats":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "bandwhich"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "packet capture is pnet, not libpcap":
    var pnet = false
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "pcap"
      if entry.name == "pnet":
        pnet = true
    check pnet
