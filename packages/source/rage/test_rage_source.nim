## The `rage` from-source recipe and its vendored crate closure.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "rage source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("rageSource")
    check spec.url == "https://static.crates.io/crates/rage/rage-0.13.0.crate"
    check spec.hashHex == RageCrateSha256
    check spec.hashHex ==
      "60109f395462d974dc4e538b4379b038126bd636d58834491a966295e66d1eda"
    check spec.extractStrip == 1

  test "publishes rage and rage-keygen, not rage-mount":
    let artifacts = registeredArtifacts("rageSource")
    var names: seq[string] = @[]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      names.add(artifact.artifactName)
    check names.len == 2
    check "rage" in names
    check "rage-keygen" in names
    # `rage-mount` needs the `mount` feature, which the recipe leaves off.
    check "rage-mount" notin names

  test "declares the Rust toolchain and a linker driver only":
    let deps = registeredNativeBuildDeps("rageSource")
    var sawCargo, sawRustc = false
    for dep in deps:
      if dep.startsWith("cargo"): sawCargo = true
      if dep.startsWith("rustc"): sawRustc = true
      check not dep.startsWith("go")
      check not dep.startsWith("cmake")
      check not dep.startsWith("pkg-config")
    check sawCargo
    check sawRustc

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/rage` pins rage-v0.13.0-x86_64-linux.tar.gz.
    check RageVersion == "0.13.0"
    check registeredFetchSpec("rageSource").url.contains("0.13.0")

suite "rage vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count matches Cargo.lock":
    # Cargo.lock of rage 0.13.0 lists 295 packages; rage itself is the
    # one not vendored.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 294

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "rage"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
