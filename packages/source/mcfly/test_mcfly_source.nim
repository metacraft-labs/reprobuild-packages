## The `mcfly` from-source recipe: the crates.io pin, the feature set it
## mirrors from nixpkgs, the toolchain it declares and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "mcfly source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("mcflySource")
    check spec.url ==
      "https://static.crates.io/crates/mcfly/mcfly-0.9.4.crate"
    check spec.hashHex == McflyCrateSha256
    check spec.hashHex ==
      "e616125d8210badeebcd7c9319ad014242e75cb144513868a6f735150addeced"
    check spec.extractStrip == 1
    check McflyVersion == "0.9.4"

  test "publishes the single command":
    let artifacts = registeredArtifacts("mcflySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mcflySource"
    check artifacts[0].artifactName == "mcfly"
    check artifacts[0].kind == dakExecutable

  test "builds the feature set it documents":
    check McflyFeatures == @["sqlite-bundled"]

  test "declares the Rust toolchain its manifest requires":
    let deps = registeredNativeBuildDeps("mcflySource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps
    # rustc links through `cc` from PATH, and the bundled SQLite is C.
    check deps.anyIt(it.startsWith("gcc"))
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for absent in ["go", "cmake", "meson", "protobuf", "protoc", "nasm"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))

  test "builds SQLite in and asks for no system library":
    check registeredBuildDeps("mcflySource").len == 0
    check not registeredNativeBuildDeps("mcflySource").anyIt(
      it.startsWith("pkg-config") or it.startsWith("sqlite"))

suite "mcfly vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # Every crates.io package of the `Cargo.lock` inside the `.crate`.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 184

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "mcfly"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the bundled SQLite is the C the closure compiles":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "libsqlite3-sys" in names
    check "openssl-sys" notin names
