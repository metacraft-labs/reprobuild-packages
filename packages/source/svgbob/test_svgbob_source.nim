## The `svgbob` from-source recipe.
##
## crates.io publishes `svgbob_cli`, its binary is `svgbob_cli`, and the
## package interface this realizes is `svgbob`. The recipe publishes both
## names; the first case pins that, so a rename on either side cannot pass
## silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "svgbob source recipe":
  test "fetches the svgbob_cli crate and publishes both command names":
    let spec = registeredFetchSpec("svgbobSource")
    check spec.url.contains("/crates/svgbob_cli/svgbob_cli-0.7.6.crate")
    check spec.hashHex == SvgbobCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("svgbobSource")
    check artifacts.len == 2
    let names = artifacts.mapIt(it.artifactName)
    check "svgbob" in names
    check "svgbob_cli" in names
    for artifact in artifacts:
      check artifact.kind == dakExecutable

  test "realizes the version the pinned nixpkgs carries":
    check SvgbobVersion == "0.7.6"

  test "declares the Rust toolchain and the linker driver, nothing else":
    # The closure is pure Rust, so no `-sys` crate needs a C compiler,
    # cmake, perl or pkg-config; `gcc` is there because rustc links the
    # executable through `cc` from PATH, as for `just` and `cargo-sort`.
    check registeredAuthoredNativeBuildDeps("svgbobSource") ==
      @["cargo >=1.92", "rustc >=1.92", "gcc >=11"]

suite "svgbob vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the crate's lock":
    # The `.crate`'s Cargo.lock lists 107 packages: `svgbob_cli` itself
    # and 106 crates.io crates.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 106

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the CLI is not in its own closure and the library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "svgbob_cli"
    check plan.anyIt(it.name == "svgbob" and it.version == SvgbobVersion)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate compiles C or links a system library":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for absent in ["cc", "cmake", "pkg-config", "ring", "openssl-sys"]:
      check absent notin names
