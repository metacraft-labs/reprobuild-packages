## The `jnv` from-source recipe.
##
## What a bump has to keep consistent: the crate URL and its digest, the
## single command, the toolchain floor its closure needs, and a vendored
## closure that stays pure Rust (the jq language is the `jaq` crates, not
## libjq).

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "jnv source recipe":
  test "fetches the jnv crate and publishes the jnv command":
    let spec = registeredFetchSpec("jnvSource")
    check spec.url ==
      "https://static.crates.io/crates/jnv/jnv-0.7.1.crate"
    check spec.hashHex == JnvCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("jnvSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "jnvSource"
    check artifacts[0].artifactName == "jnv"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the release archive fetches":
    check JnvVersion == "0.7.1"
    let versions = registeredVersions("jnvSource")
    check versions.len == 1
    check versions[0].version == JnvVersion
    check versions[0].sourceUrl == JnvCrateUrl

  test "declares the Rust toolchain the closure needs, and a linker driver":
    let deps = registeredAuthoredNativeBuildDeps("jnvSource")
    check "cargo >=1.88" in deps
    check "rustc >=1.88" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps

  test "claims no C build tools and no run-time dependency":
    let deps = registeredAuthoredNativeBuildDeps("jnvSource")
    for absent in ["cmake", "perl", "nasm", "clang", "pkg-config", "jq"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredRuntimeDeps("jnvSource").len == 0

suite "jnv vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 206

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "jnv"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "jq comes from the jaq crates, and no C library is vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for jaq in ["jaq-core", "jaq-std", "jaq-json"]:
      check jaq in names
    for cBearing in ["jq-sys", "onig_sys", "ring", "openssl-sys", "zstd-sys",
                     "libz-sys", "lua-src"]:
      check cBearing notin names
