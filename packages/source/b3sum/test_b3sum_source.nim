## The `b3sum` from-source recipe.
##
## The recipe realizes the `b3sum` identity that reprobuild's standard
## library declares (every from-source recipe uses that command to check its
## fetched archives), so this catalog adds no interface of its own; the
## second suite checks the recipe builds the command that identity names.
## The vendored closure is checked for its shape and internal consistency; a
## manifest that passes and is still wrong fails at the first build, because
## every crate is checked against its digest as it is fetched.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "b3sum source recipe":
  test "pins the crates.io release by the index checksum":
    let spec = registeredFetchSpec("b3sumSource")
    check spec.kind == dfkTarball
    check spec.url == "https://static.crates.io/crates/b3sum/b3sum-1.8.9.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "4390d6ecf45d88da35b574b7725112984949923908e783dcf2a26a9026b33746"
    check spec.extractStrip == 1

    let versions = registeredVersions("b3sumSource")
    check versions.len == 1
    check versions[0].version == B3sumVersion
    check versions[0].sourceRevision == B3sumVersion
    check versions[0].sourceUrl == B3sumCrateUrl
    check versions[0].sourceRepository == B3sumSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("b3sumSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "b3sumSource"
    check artifacts[0].artifactName == "b3sum"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the edition's minimum and a C compiler":
    let deps = registeredAuthoredNativeBuildDeps("b3sumSource")
    check deps == @["cargo >=1.85", "rustc >=1.85", "gcc >=11"]
    check registeredBuildDeps("b3sumSource").len == 0
    check registeredRuntimeDeps("b3sumSource").len == 0

  test "makes a missing SIMD assembly build fail instead of degrade":
    check B3sumBuildEnv == [("BLAKE3_CI", "1")]
    resetBuildActionRegistry()
    buildB3sumSourcePackage()
    var cargoActions = 0
    for action in registeredBuildActions():
      if action.call.packageName == "cargo":
        inc cargoActions
        check ("BLAKE3_CI", "1") in action.env
    # `cargo build` and `cargo install`.
    check cargoActions == 2

suite "b3sum identity":
  test "builds the command the standard library's identity names":
    let hits = registeredPackages().filterIt(it.packageName == "b3sum")
    check hits.len == 1
    if hits.len == 1:
      let names = hits[0].nixProvisioning.mapIt(it.executablePath.extractFilename)
      check names.len > 0
      check names.allIt(it == registeredArtifacts("b3sumSource")[0].artifactName)

suite "b3sum vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # Upstream's Cargo.lock holds 58 packages: b3sum itself and 57 crates
    # from crates.io.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 57

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure and nothing appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "b3sum"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C is the one documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "blake3" in names
    check "cc" in names
    check plan.filterIt(it.name == "blake3")[0].version == B3sumVersion
