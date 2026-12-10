## Contract tests for the bupstash source recipe.
##
## bupstash is a cargo build of the crate upstream published, vendored from
## its own `Cargo.lock`, that links the catalog's libsodium through
## pkg-config. These tests hold the crate pin, the vendored closure, the
## libsodium wiring and the one artifact.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

suite "bupstashSource source recipe":
  test "pins the crate upstream published":
    let spec = registeredFetchSpec("bupstashSource")
    check spec.packageName == "bupstashSource"
    check spec.url == BupstashCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/bupstash/bupstash-0.12.0.crate"
    check spec.hashHex == BupstashCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The crate wraps its tree in `bupstash-0.12.0/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("bupstashSource")
    check versions.len == 1
    check versions[0].version == BupstashVersion
    check versions[0].sourceRevision == "v" & BupstashVersion
    check versions[0].sourceRepository == BupstashSourceRepository

  test "declares the Rust and C toolchains and libsodium":
    check registeredAuthoredNativeBuildDeps("bupstashSource") ==
      @BupstashNativeBuildDeps
    check registeredBuildDeps("bupstashSource") == @BupstashBuildDeps
    check registeredRuntimeDeps("bupstashSource") == @BupstashRuntimeDeps
    let native = registeredNativeBuildDeps("bupstashSource")
    for tool in ["cargo", "rustc", "gcc", "pkg-config"]:
      check native.anyIt(it.startsWith(tool))
    # Pre-generated bindings, bundled SQLite: no bindgen, no system SQLite.
    let all = native & registeredBuildDeps("bupstashSource")
    for absent in ["clang", "llvm", "sqlite", "zstd", "lz4", "ronn"]:
      check not all.anyIt(it.startsWith(absent))

  test "points pkg-config at the catalog's libsodium":
    let env = bupstashEnv("/install/libsodium")
    check env == @[
      ("PKG_CONFIG_PATH", "/install/libsodium/usr/lib/pkgconfig"),
      ("PKG_CONFIG_SYSROOT_DIR", "/install/libsodium"),
    ]
    check LibsodiumRecipe == "libsodium"
    check BupstashBuildDeps[0].startsWith(LibsodiumRecipe & " ")

  test "publishes the bupstash command":
    let artifacts = registeredArtifacts("bupstashSource")
    check artifacts.mapIt(it.artifactName) == @["bupstash"]
    check artifacts[0].packageName == "bupstashSource"
    check artifacts[0].kind == dakExecutable

suite "bupstash vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 104 crates: every package of the crate's `Cargo.lock` but bupstash.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 104

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "bupstash"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C it compiles is bundled, and libsodium is not vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for bundled in ["libsqlite3-sys", "zstd-sys", "lz4-sys", "blake3", "cc",
                    "pkg-config"]:
      check bundled in names
    # libsodium comes from the catalog, not from a `-sys` crate.
    check "libsodium-sys" notin names
