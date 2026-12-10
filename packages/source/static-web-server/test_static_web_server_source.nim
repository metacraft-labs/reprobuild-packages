## The `static-web-server` from-source recipe.
##
## The crate, the command and the package interface are all
## `static-web-server`. What sets the recipe apart from the catalog's other
## Rust tools is the environment its build scripts see: four crates compile
## bundled C, and two of them would link a host library through pkg-config
## if one were found. The tests pin the switches that keep them on their
## bundled sources.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc cargoActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

suite "static-web-server source recipe":
  test "fetches the crate by the checksum the crates.io index records":
    let spec = registeredFetchSpec("staticWebServerSource")
    check spec.url == StaticWebServerCrateUrl
    check spec.url.contains(
      "/crates/static-web-server/static-web-server-2.44.3.crate")
    check spec.hashHex == StaticWebServerCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("staticWebServerSource")
    check versions.len == 1
    check versions[0].version == StaticWebServerVersion
    check versions[0].sourceRevision == "v" & StaticWebServerVersion
    check versions[0].sourceUrl == StaticWebServerCrateUrl
    check versions[0].sourceRepository == StaticWebServerSourceRepository

  test "declares the crate's minimum Rust and the C toolchain where cc uses it":
    let deps = registeredNativeBuildDeps("staticWebServerSource")
    check "cargo >=1.88" in deps
    check "rustc >=1.88" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    for absent in ["nasm", "perl", "cmake", "clang", "go", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("staticWebServerSource").len == 0
    check registeredRuntimeDeps("staticWebServerSource").len == 0

  test "keeps the -sys crates on their bundled C in both cargo steps":
    resetBuildActionRegistry()
    buildStaticWebServerSourcePackage()
    let actions = cargoActions()
    var steps: seq[string]
    for action in actions:
      steps.add(action.call.subcommand)
      for pair in StaticWebServerBuildEnv:
        check pair in action.env
    check "build" in steps
    check "install" in steps
    check ("LIBGIT2_NO_PKG_CONFIG", "1") in StaticWebServerBuildEnv
    check ("LIBZ_SYS_STATIC", "1") in StaticWebServerBuildEnv
    check StaticWebServerBuildEnv.anyIt(it[0] == "SOURCE_DATE_EPOCH")
    # shadow-rs's nested `cargo tree` would otherwise cache rustc's version
    # in `target/` under the read-only source tree.
    check ("CARGO_CACHE_RUSTC_INFO", "0") in StaticWebServerBuildEnv
    # Asking zstd-sys for pkg-config would undo the bundled build.
    check not StaticWebServerBuildEnv.anyIt(it[0] == "ZSTD_SYS_USE_PKG_CONFIG")
    check not StaticWebServerBuildEnv.anyIt(it[0] == "LIBGIT2_NO_VENDOR")

  test "publishes the static-web-server command":
    let artifacts = registeredArtifacts("staticWebServerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "static-web-server"
    check artifacts[0].kind == dakExecutable

suite "static-web-server vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # Every package of upstream's Cargo.lock except the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 322

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "static-web-server"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["ring", "zstd-sys", "libgit2-sys", "libz-sys", "cc"]:
      check crate in names
    # In the lock for the FIPS feature set, which the default build leaves
    # out.
    check "aws-lc-fips-sys" in names
