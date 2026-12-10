## The `fclones` from-source recipe and the interface it realizes.
##
## The recipe and `packages/interfaces/fclones` are two realizations of one
## package: a consumer that selects either one must get the same `fclones`
## command at the same version, so the first suite reads both back. The
## release profile the recipe restores is part of what it builds, and is
## pinned here too. The vendored closure is checked for its shape and
## internal consistency; every crate is also checked against its digest as
## it is fetched.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/fclones/repro as fclonesInterface

proc interfacePackage(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "fclones")
  doAssert hits.len == 1, "expected one fclones interface, found " & $hits.len
  hits[0]

suite "fclones source recipe":
  test "pins the crates.io release by the index checksum":
    let spec = registeredFetchSpec("fclonesSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://static.crates.io/crates/fclones/fclones-0.35.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "07c8826d548405e2704714794a9d4d556f6b07e90bab233e2f2bd06375a056b5"
    check spec.extractStrip == 1

    let versions = registeredVersions("fclonesSource")
    check versions.len == 1
    check versions[0].version == FclonesVersion
    check versions[0].sourceRevision == "v" & FclonesVersion
    check versions[0].sourceUrl == FclonesCrateUrl
    check versions[0].sourceRepository == FclonesSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("fclonesSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "fclonesSource"
    check artifacts[0].artifactName == "fclones"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the crate's rust-version and a C compiler":
    let deps = registeredAuthoredNativeBuildDeps("fclonesSource")
    check deps == @["cargo >=1.74", "rustc >=1.74", "gcc >=11"]
    check registeredBuildDeps("fclonesSource").len == 0
    check registeredRuntimeDeps("fclonesSource").len == 0

  test "builds and installs with upstream's release profile":
    resetBuildActionRegistry()
    buildFclonesSourcePackage()
    var cargoActions = 0
    for action in registeredBuildActions():
      if action.call.packageName == "cargo":
        inc cargoActions
        check ("CARGO_PROFILE_RELEASE_LTO", "true") in action.env
        check ("CARGO_PROFILE_RELEASE_PANIC", "abort") in action.env
    # `cargo build` and `cargo install`.
    check cargoActions == 2

suite "fclones interface":
  test "realizes the same version and command as the recipe":
    let pkg = interfacePackage()
    check pkg.executables.mapIt(it.exportName) == @["fclones"]
    let versions = registeredVersions("fclones")
    check versions.len == 1
    check versions[0].version == FclonesVersion

  test "offers upstream's static Linux x86_64 archive":
    let arms = interfacePackage().tarballProvisioning
    check arms.len == 1
    let arm = arms[0]
    check arm.cpu == "x86_64"
    check arm.os == "linux"
    check arm.detail.version == FclonesVersion
    check arm.url == "https://github.com/pkolaczk/fclones/releases/download/" &
      "v0.35.0/fclones-0.35.0-linux-musl-x86_64.tar.gz"
    check arm.sha256 ==
      "9eae0466e5b78871cf25822e503ee9efbfa28dc36cc167060c4a4920306389ac"
    check arm.archiveType == "tar.gz"
    # The archive's one file is `target/x86_64-unknown-linux-musl/release/fclones`.
    check arm.stripComponents == 3
    check arm.executablePath == "fclones"
    check arm.lockIdentity.endsWith(arm.sha256)

suite "fclones vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # The crate's Cargo.lock holds 198 packages: fclones itself and 197
    # crates from crates.io.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 197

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
      check entry.name != "fclones"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C on Linux is the one documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "blake3" in names
    check "cc" in names
