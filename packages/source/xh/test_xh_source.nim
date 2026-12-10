## The `xh` from-source recipe: what it fetches, what it declares and
## the closure it vendors. These check the recipe's contract, not that a
## build of it succeeds.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "xh source recipe":
  test "pins the crates.io release by the checksum crates.io publishes":
    let spec = registeredFetchSpec("xhSource")
    check spec.url == XhCrateUrl
    check spec.url.endsWith("/crates/xh/xh-0.26.3.crate")
    check spec.hashHex == XhCrateSha256
    check spec.extractStrip == 1
    check XhVersion == "0.26.3"

  test "publishes the single command":
    let artifacts = registeredArtifacts("xhSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "xh"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, and the C driver where rustc links with it":
    let deps = registeredNativeBuildDeps("xhSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "builds rustls and links no OpenSSL":
    check registeredBuildDeps("xhSource").len == 0
    let deps = registeredNativeBuildDeps("xhSource")
    for absent in ["openssl", "nasm", "perl", "cmake", "clang", "go"]:
      check not deps.anyIt(it.startsWith(absent))

  test "pins aws-lc to its cc builder, so cmake is never needed":
    check ("AWS_LC_SYS_CMAKE_BUILDER", "0") in XhEnv

suite "xh vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned lockfile's":
    # 373 is the number of crates.io entries in upstream's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 373

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["xh"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "aws-lc-sys" in names
    check "onig_sys" in names
    # In the lockfile for the `native-tls` feature, which is not built.
    check "openssl-sys" in names
