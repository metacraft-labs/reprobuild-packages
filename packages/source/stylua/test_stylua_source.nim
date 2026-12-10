## The `stylua` from-source recipe.
##
## Pins the crates.io release, the dialect features Nixpkgs builds with,
## and the vendored closure the recipe was generated from.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "stylua source recipe":
  test "fetches the stylua crate at the pinned release":
    let spec = registeredFetchSpec("styluaSource")
    check spec.url ==
      "https://static.crates.io/crates/stylua/stylua-2.6.0.crate"
    check spec.hashHex == StyluaCrateSha256
    check spec.hashHex ==
      "266dd1a94f4f6743235c61d05836aac3e9ba034dadf9bf27b9f032f266f3b8eb"
    check spec.extractStrip == 1

  test "publishes the single stylua command":
    let artifacts = registeredArtifacts("styluaSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "stylua"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the release-archive interface carries":
    check StyluaVersion == "2.6.0"

  test "enables Nixpkgs' default Lua dialects":
    check styluaFeatureList() == @["lua54", "luajit", "luau"]

  test "declares the Rust toolchain and the linker driver only":
    let deps = registeredNativeBuildDeps("styluaSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "nasm", "perl", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

suite "stylua vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 145 is the number of registry crates in the Cargo.lock the 2.6.0
    # crate ships.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 145

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "stylua"

  test "no crate needs a C toolchain of its own":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for sys in ["cc", "cmake", "openssl-sys", "ring"]:
      check sys notin names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
