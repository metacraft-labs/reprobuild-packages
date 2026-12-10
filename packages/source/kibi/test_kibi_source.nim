## Contract tests for the `kibi` source recipe: the pinned crate, the
## toolchain it declares, and the vendored crate closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "kibi source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("kibiSource")
    check spec.kind == dfkTarball
    check spec.url == "https://static.crates.io/crates/kibi/kibi-0.3.3.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "d9e6f87dddf9287d0127b625239b8f8ed1c8699c52ebfeb4cee38d813b6d2a33"
    check spec.extractStrip == 1

    let versions = registeredVersions("kibiSource")
    check versions.len == 1
    check versions[0].version == KibiVersion
    check versions[0].sourceRepository == KibiRepository

  test "publishes the kibi command":
    let artifacts = registeredArtifacts("kibiSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "kibi"
    check artifacts[0].kind == dakExecutable

  test "the toolchain floor is the crate's rust-version":
    let deps = registeredNativeBuildDeps("kibiSource")
    check "cargo >=1.93" in deps
    check "rustc >=1.93" in deps
    # The linker, and nothing else C: the closure compiles no C.
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "perl", "clang", "make"]:
      check not deps.anyIt(it.startsWith(absent))

suite "kibi vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the crate's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == KibiVendoredCrates

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "kibi"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate in the closure builds C":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for cBuilding in ["cc", "cmake", "pkg-config"]:
      check cBuilding notin names
